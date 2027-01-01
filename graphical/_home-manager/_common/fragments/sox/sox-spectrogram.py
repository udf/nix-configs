import argparse
import asyncio
import enum
import functools
import logging
import shlex
import sys
import tempfile
from collections.abc import Iterator
from dataclasses import dataclass
from pathlib import Path
from typing import NamedTuple, cast

import aiostream
from aiostream.core import Stream
from rich.console import Console
from rich.logging import RichHandler
from rich.progress import Progress, TaskID
from utils import (
  Box,
  CommandResult,
  CountingIterator,
  run_command,
  threaded_generator,
  walk_files,
)

logger = logging.getLogger('main')


class SourceDestPathPair(NamedTuple):
  src: Path
  dest: Path


class ExitCode(enum.IntFlag):
  ArgsError = enum.auto()
  SoxError = enum.auto()
  ViewerError = enum.auto()


@dataclass
class Args:
  log_level: str
  viewer: str
  view_when_done: bool
  no_wait: bool
  paths: list[str]


def parse_args() -> Args:
  parser = argparse.ArgumentParser(
    prog='sox-spectrogram',
    description='Generate SoX spectrograms for audio files.',
  )
  parser.add_argument(
    '--log-level',
    default='INFO',
    choices=tuple(logging.getLevelNamesMapping().keys()),
    help='Set the logging level',
  )
  parser.add_argument(
    '--viewer',
    default='',
    help='Program to run to view the resulting spectrograms, it will be run as "viewer {path to first spectrogram}"',
  )
  parser.add_argument(
    '--view-when-done',
    action='store_true',
    help='If set, opens the viewer after all spectrograms are generated (default is as soon as the first one is generated)',
  )
  parser.add_argument(
    '--no-wait',
    action='store_true',
    help='If set, exits immediately instead of waiting for the viewer program to exit. Note that this will skip cleaning up the output directory',
  )
  parser.add_argument('paths', nargs='+', help='audio files or directories')
  namespace = parser.parse_args()
  return Args(
    log_level=cast(str, namespace.log_level),
    viewer=cast(str, namespace.viewer),
    view_when_done=cast(bool, namespace.view_when_done),
    no_wait=cast(bool, namespace.no_wait),
    paths=cast(list[str], namespace.paths),
  )


def validate_paths(paths: list[Path]) -> bool:
  missing_paths = [path for path in paths if not path.exists()]
  if missing_paths:
    logger.error(
      'The following paths were not found: %s', [str(path) for path in missing_paths]
    )
    return False
  return True


def calculate_output_paths(
  output_parent: Path, src_paths: list[Path]
) -> list[SourceDestPathPair]:
  if len(src_paths) == 1:
    return [SourceDestPathPair(src_paths[0], output_parent)]
  seen_dirnames = set()
  path_pairs: list[SourceDestPathPair] = []
  for src_path in src_paths:
    dest_dirname = src_path.stem
    suffix = 1
    while dest_dirname in seen_dirnames:
      dest_dirname = f'{src_path.stem}_{suffix}'
      suffix += 1
    seen_dirnames.add(dest_dirname)
    path_pairs.append(SourceDestPathPair(src_path, output_parent / dest_dirname))
  return path_pairs


async def get_supported_extensions() -> set[str] | None:
  result = await run_command(['sox', '--help'])
  if result.error:
    return None

  output = ((result.stdout or b'') + (result.stderr or b'')).decode(errors='replace')
  if result.process is None or result.process.returncode != 0:
    logger.error('`sox --help` failed; will process every file!')
    return None

  for line in output.splitlines():
    if line.strip().startswith('AUDIO FILE FORMATS:'):
      formats = line.split(':', 1)[1].split()
      if formats:
        return {fmt.lower().lstrip('.') for fmt in formats}

  logger.error('Could not parse `sox --help`; will process every file!')
  return None


def is_supported(path: Path, supported_extensions: set[str] | None) -> bool:
  if supported_extensions is None:
    return True
  suffix = path.suffix.lower().lstrip('.')
  if suffix in supported_extensions:
    return True
  logger.info('Skipping unsupported "%s" file: "%s"', path.suffix, path)
  return False


def iter_targets_from_paths(
  paths: list[SourceDestPathPair], supported_extensions: set[str] | None
) -> Iterator[SourceDestPathPair]:
  for src_path, dest_path in paths:
    if src_path.is_file():
      if not is_supported(src_path, supported_extensions):
        continue
      yield SourceDestPathPair(src_path, dest_path)
      continue

    if src_path.is_dir():
      for file_path in walk_files(src_path):
        if not is_supported(file_path, supported_extensions):
          continue
        yield SourceDestPathPair(
          file_path, dest_path / file_path.parent.relative_to(src_path)
        )
      continue

    logger.warning(
      'Skipping path "%s" because it is neither a file nor a directory', src_path
    )


async def generate_spectrogram(input_path: Path, output_path: Path) -> Path | None:
  result = await run_command([
    'sox',
    str(input_path.resolve()),
    '--null',
    'spectrogram',
    '-t',
    str(input_path),
    '-o',
    str(output_path),
  ])
  if result.error:
    return None
  if result.process is not None and result.process.returncode == 0:
    return output_path


async def generate_spectrogram_task(
  path: SourceDestPathPair,
  prog: Progress,
  task: TaskID,
  target_iter: CountingIterator[SourceDestPathPair],
) -> Path | None:
  output_path = path.dest / f'{path.src.name}.png'
  try:
    path.dest.mkdir(parents=True, exist_ok=True)
    return await generate_spectrogram(path.src, output_path)
  except Exception:
    logger.exception('Error generating spectrogram for %s', path.src)
  finally:
    prog.update(task, advance=1, total=target_iter.count)


def open_viewer_on_first_result(
  viewer_command: list[str],
  view_when_done: bool,
  viewer_task: Box[asyncio.Task[CommandResult]],
):
  opened = False

  def open_viewer(result: Path | None) -> None:
    nonlocal opened
    if opened or not result or not viewer_command or view_when_done:
      return
    opened = True
    logger.info('Opening viewer...')
    viewer_task.value = asyncio.create_task(
      run_command(
        [*viewer_command, str(result)],
        stdout=None,
        stderr=None,
      )
    )

  return open_viewer


async def consume_spectrogram_stream(
  stream: Stream[Path | None],
) -> tuple[int, Path | None]:
  exit_code = 0
  first_result = None
  async with stream.stream() as s:
    async for result in s:
      if not result:
        exit_code |= ExitCode.SoxError
        continue
      logger.info('Generated "%s"', result)
      if not first_result:
        first_result = result
  return exit_code, first_result


async def finalise(
  exit_code: int,
  first_result: Path | None,
  viewer_command: list[str],
  view_when_done: bool,
  no_wait: bool,
  output_dir: tempfile.TemporaryDirectory[str],
  viewer_task: Box[asyncio.Task[CommandResult]],
) -> int:
  logger.info('Done! Output directory is "%s"', output_dir.name)

  if viewer_command and view_when_done and first_result:
    viewer_task.value = asyncio.create_task(
      run_command([*viewer_command, str(first_result)])
    )

  if viewer_task.value and not no_wait:
    logger.info('Waiting for viewer process to exit...')
    await viewer_task.value
    logger.info('Cleaning up output directory...')
    output_dir.cleanup()

  if viewer_task.value:
    try:
      result = viewer_task.value.result()
      if result.error or result.process is None or result.process.returncode != 0:
        exit_code |= ExitCode.ViewerError
    except asyncio.InvalidStateError:
      pass

  return exit_code


async def main() -> int:
  args = parse_args()
  term = Console()
  logging.basicConfig(
    level=logging.getLevelNamesMapping().get(args.log_level),
    format='%(message)s',
    handlers=[RichHandler(console=term, show_time=False)],
  )

  paths = [Path(path) for path in args.paths]
  if not validate_paths(paths):
    return ExitCode.ArgsError

  output_dir = tempfile.TemporaryDirectory(prefix='sox-specs', delete=False)
  logger.info('Output directory is "%s"', output_dir.name)
  path_targets = calculate_output_paths(Path(output_dir.name), paths)

  logger.info(
    'Output paths:\n%s',
    '\n'.join(f'"{target.src}" -> {target.dest}' for target in path_targets),
  )

  viewer_command = shlex.split(args.viewer)
  viewer_task = Box[asyncio.Task[CommandResult]]()
  supported_extensions = await get_supported_extensions()
  target_iter = CountingIterator(
    iter_targets_from_paths(path_targets, supported_extensions)
  )
  with Progress(console=term) as prog:
    task = prog.add_task('Generating spectrograms...', total=None)
    stream = aiostream.stream.map(
      threaded_generator(target_iter),
      functools.partial(
        generate_spectrogram_task, prog=prog, task=task, target_iter=target_iter
      ),
      task_limit=4,
      ordered=True,
    ) | aiostream.stream.action.pipe(
      open_viewer_on_first_result(viewer_command, args.view_when_done, viewer_task)
    )
    exit_code, first_result = await consume_spectrogram_stream(stream)

  exit_code = await finalise(
    exit_code,
    first_result,
    viewer_command,
    args.view_when_done,
    args.no_wait,
    output_dir,
    viewer_task,
  )

  return exit_code


if __name__ == '__main__':
  sys.exit(asyncio.run(main()))
