import asyncio
import logging
import os
import shlex
from collections.abc import AsyncGenerator, Iterator
from dataclasses import dataclass
from pathlib import Path
from typing import IO, Any, NamedTuple, TypedDict, Unpack, cast, override

logger = logging.getLogger('main')


class SubprocessKwargs(TypedDict, total=False):
  stdin: int | IO[Any] | None
  limit: int
  cwd: str
  env: dict[str, str] | None
  start_new_session: bool
  pass_fds: tuple[int, ...] | list[int]
  close_fds: bool
  restore_signals: bool


class CommandResult(NamedTuple):
  process: asyncio.subprocess.Process | None
  stdout: bytes | None
  stderr: bytes | None
  error: Exception | None = None


@dataclass
class Box[T]:
  value: T | None = None


def walk_files(path: Path) -> Iterator[Path]:
  for root, _dirs, files in os.walk(path):
    root = Path(root)
    for file in files:
      yield root / file


async def threaded_generator[T](
  generator: Iterator[T], queue_size: int = 1024
) -> AsyncGenerator[T, None]:
  loop = asyncio.get_running_loop()
  queue: asyncio.Queue[T | object] = asyncio.Queue(queue_size)
  DONE_SENTINEL = object()

  def _gen_thread() -> None:
    try:
      for item in generator:
        asyncio.run_coroutine_threadsafe(queue.put(item), loop).result()
    finally:
      asyncio.run_coroutine_threadsafe(queue.put(DONE_SENTINEL), loop).result()

  gen_task = asyncio.create_task(asyncio.to_thread(_gen_thread))
  try:
    while True:
      item = await queue.get()
      if item is DONE_SENTINEL:
        break
      yield cast(T, item)
  finally:
    await gen_task


class CountingIterator[T](Iterator[T]):
  def __init__(self, iterator: Iterator[T]) -> None:
    self._iterator: Iterator[T] = iter(iterator)
    self.count: int = 0

  @override
  def __iter__(self) -> 'CountingIterator[T]':
    return self

  @override
  def __next__(self) -> T:
    item = next(self._iterator)
    self.count += 1
    return item


async def run_command(
  command: list[str],
  stdout: int | IO[Any] | None = asyncio.subprocess.PIPE,
  stderr: int | IO[Any] | None = asyncio.subprocess.PIPE,
  **kwargs: Unpack[SubprocessKwargs],
) -> CommandResult:
  cmdline = shlex.join(command)
  logger.debug('Running %s', cmdline)
  try:
    proc = await asyncio.create_subprocess_exec(
      command[0],
      *command[1:],
      stdout=stdout,
      stderr=stderr,
      **kwargs,
    )
    logger.debug('Ran "%s"; pid: %s', cmdline, proc.pid)
  except Exception as exc:
    logger.exception('Could not run `%s`', cmdline)
    return CommandResult(None, b'', b'', exc)

  wait_task = asyncio.create_task(proc.wait())
  communicate_task = asyncio.create_task(proc.communicate())
  done, _ = await asyncio.wait(
    {wait_task, communicate_task}, return_when=asyncio.FIRST_COMPLETED
  )

  if communicate_task in done:
    proc_stdout, proc_stderr = communicate_task.result()
  else:
    streams = [stream for stream in (proc.stdout, proc.stderr) if stream is not None]
    if all(getattr(stream, '_eof', False) for stream in streams):
      proc_stdout, proc_stderr = await communicate_task
    else:
      communicate_task.cancel()
      try:
        await communicate_task
      except asyncio.CancelledError:
        pass

      proc_stdout = (
        bytes(getattr(proc.stdout, '_buffer')) if proc.stdout is not None else None
      )
      proc_stderr = (
        bytes(getattr(proc.stderr, '_buffer')) if proc.stderr is not None else None
      )

  await wait_task
  if proc.returncode != 0:
    logger.warning(
      'Command `%s` returned error code %s; output:\n%s\n%s',
      cmdline,
      proc.returncode,
      proc_stdout,
      proc_stderr,
    )
  return CommandResult(proc, proc_stdout, proc_stderr)
