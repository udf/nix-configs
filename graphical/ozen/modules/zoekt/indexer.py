#!/usr/bin/env python3
"""Zoekt repository sync + indexer.

Reads the declarative repository map from $CACHE_DIRECTORY/repositories.json 
prunes stale repos/shards, fetches each declared bare repo, and re-indexes with zoekt-git-index
"""

import asyncio
import json
import os
import re
import sys
from pathlib import Path
from urllib.parse import quote, urlparse

MAX_CONCURRENCY = 2

CACHE_DIR = Path(os.environ["CACHE_DIRECTORY"])
REPOS_DIR = CACHE_DIR / "repos"
INDEX_DIR = CACHE_DIR / "index"


def log(level: str, message: str) -> None:
  print(f"<{level}>{message}", flush=True)


async def run(cmd: list[str], cwd: Path | None = None) -> None:
  proc = await asyncio.create_subprocess_exec(
    *cmd,
    cwd=cwd,
    stdout=asyncio.subprocess.PIPE,
    stderr=asyncio.subprocess.STDOUT,
  )
  stdout, _ = await proc.communicate()
  if proc.returncode != 0:
    raise RuntimeError(
      f"command failed ({proc.returncode}): {' '.join(cmd)}\n"
      f"{stdout.decode(errors='replace').strip()}"
    )


def repo_host_path(url: str) -> str:
  """Normalize a git URL to host/path without .git suffix."""
  parsed = urlparse(url)
  # Handle SCP-style git@github.com:owner/repo.git as well as https://
  if not parsed.scheme and ":" in url and "@" in url.split(":", 1)[0]:
    host, path = url.split("@", 1)[1].split(":", 1)
    raw = f"{host}/{path}"
  else:
    raw = f"{parsed.netloc}{parsed.path}"
  return raw.removesuffix(".git").strip("/")


def expected_shard_prefix(url: str) -> str:
  """Return the URL-encoded prefix zoekt uses to name shards for a repo."""
  return quote(repo_host_path(url), safe="")


def prune_stale(active_repos: set[str], active_shards: set[str]) -> None:
  """Remove bare clones and shards for repos no longer declared."""
  for repo_dir in REPOS_DIR.glob("*.git"):
    repo_name = repo_dir.name[:-len(".git")]
    if repo_name not in active_repos:
      log("5", f"Removing stale repository {repo_name}")
      _remove_tree(repo_dir)

  for shard in INDEX_DIR.glob("*.zoekt"):
    # zoekt names shards <prefix>_v<N>.zoekt; strip the version suffix.
    stem = shard.name[:-len(".zoekt")]
    shard_prefix = stem.rsplit("_v", 1)[0] if "_v" in stem else stem
    if shard_prefix not in active_shards:
      log("5", f"Removing stale shard {shard.name}")
      shard.unlink(missing_ok=True)


def _remove_tree(path: Path) -> None:
  if path.is_dir() and not path.is_symlink():
    for child in path.iterdir():
      _remove_tree(child)
  path.unlink(missing_ok=True)


def repo_dir_name(url: str, repo_name: str | None = None) -> str:
  """Clone directory name for a repository URL, or an explicit repoName."""
  if repo_name:
    return re.sub(r"[^A-Za-z0-9._-]", "_", repo_name)
  return re.sub(r"[^A-Za-z0-9._-]", "_", repo_host_path(url))


async def sync_and_index(
  url: str,
  branches: list[str],
  repo_name: str | None,
  semaphore: asyncio.Semaphore,
) -> None:
  async with semaphore:
    name = repo_name or repo_dir_name(url)
    repo_path = REPOS_DIR / f"{name}.git"
    try:
      if not repo_path.is_dir():
        log("5", f"Cloning {name}")
        await run(["git", "clone", "--bare", url, str(repo_path)])
      else:
        log("5", f"Syncing {name}")
        await run([
          "git",
          "-C",
          str(repo_path),
          "fetch",
          "--prune",
          "origin",
          "+refs/heads/*:refs/heads/*",
        ])

      log("5", f"Indexing {name}")
      await run([
        "zoekt-git-index",
        "-index",
        str(INDEX_DIR),
        "-branches",
        ",".join(branches),
        str(repo_path),
      ])
    except Exception as exc:
      log("3", f"Failed to sync/index {name}: {exc}")


async def main() -> None:
  REPOS_DIR.mkdir(parents=True, exist_ok=True)
  INDEX_DIR.mkdir(parents=True, exist_ok=True)

  config_file = CACHE_DIR / "repositories.json"
  # Map of git URL => {branches: [...], repoName?: str}; keys are URLs, so
  # duplicates are impossible and shard prefixes derive from the key itself.
  repositories = json.loads(config_file.read_text())
  active_repos = {repo_dir_name(url, repo.get("repoName")) for url, repo in repositories.items()}
  # Shards are named from the URL-encoded repo URL (the map key).
  active_shards = {expected_shard_prefix(url) for url in repositories}

  prune_stale(active_repos, active_shards)

  semaphore = asyncio.Semaphore(MAX_CONCURRENCY)
  await asyncio.gather(
    *(
      sync_and_index(url, repo.get("branches", ["HEAD"]), repo.get("repoName"), semaphore)
      for url, repo in repositories.items()
    )
  )


if __name__ == "__main__":
  try:
    asyncio.run(main())
  except Exception as exc:
    log("3", f"indexer aborted: {exc}")
  # always exit 0 so that the webserver restart hook (OnSuccess) fires
  sys.exit(0)
