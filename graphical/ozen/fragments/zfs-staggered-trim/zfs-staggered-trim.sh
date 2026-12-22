set -uo pipefail

mapfile -t pools < <(zpool list -Pjv | jq -r '.pools | keys[]')
for pool in "${pools[@]}"; do
  (
    echo "[$pool] Starting sequential per-vdev trim..."
    for vdev in $(zpool list -Pjv "$pool" | jq -r '.. | objects | select(.vdev_type? == "disk") | .path // .name'); do
      echo "[$pool] Trimming $vdev..."
      rc=0
      zpool trim -w -r 150M "$pool" "$vdev" || rc=$?
      if (( rc )); then
        echo "[$pool] WARNING: trim failed for $vdev (rc=$rc)" >&2
      fi
    done
    echo "[$pool] Trim complete."
  ) &
done

wait
