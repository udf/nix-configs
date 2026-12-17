#!/usr/bin/env bash
set -e

[ -z "$1" ] && echo "No host supplied" && exit 1

echo "Running prebuild.sh..."
./prebuild.sh

SSH_OPTS="-o ControlMaster=auto -o ControlPath=/tmp/rsync-%C.sock -o ControlPersist=60s"

for host in "$@"; do
  echo "Syncing to $host..."
  rsync -e "ssh $SSH_OPTS" -rah --info=progress2 --exclude=flake.lock --delete ./ $host:~/nixos/
  rsync -e "ssh $SSH_OPTS" -rah --info=progress2 --existing --ignore-existing --delete  ./ $host:~/nixos/

  echo "Updating lockfiles on $host..."
  rsync -e "ssh $SSH_OPTS" -au --info=progress2 \
    --include='*/' --include='flake.lock' --exclude='*' \
    ./ "$host:~/nixos/"

  echo "Pulling lockfiles from $host..."
  rsync -e "ssh $SSH_OPTS" -au --info=progress2 \
    --include='*/' --include='flake.lock' --exclude='*' \
    "$host:~/nixos/" ./
done
