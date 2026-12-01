#!/data/data/com.termux/files/usr/bin/bash
# Run only after completely closing Godot. No forced reset or git clean.
set -euo pipefail
cd "$HOME/storage/shared/GodotProjects/Mayhem"
wait_mode=0
clean=0
case "${1:-}" in
  --wait) wait_mode=1 ;;
  --clean-cache) clean=1 ;;
  "") ;;
  *) echo "Usage: mayhem-update [--wait|--clean-cache]"; exit 2 ;;
esac
echo "Godot must remain closed until this command exits."
ref=refs/remotes/origin/preview/pip-mobile
deadline=$((SECONDS+1800))
while true; do
  if ! git fetch --no-tags origin refs/heads/preview/pip-mobile:$ref; then
    if [ "$wait_mode" -eq 0 ]; then exit 1; fi
    echo "Network unavailable; retrying."
  else
    current=$(git rev-parse HEAD)
    target=$(git rev-parse "$ref")
    if [ "$current" = "$target" ]; then
      if [ "$wait_mode" -eq 0 ]; then break; fi
    elif git merge-base --is-ancestor "$current" "$target"; then
      if [ -n "$(git ls-files -- .godot)" ]; then echo "Tracked cache detected; refusing cache deletion."; exit 1; fi
      git merge --ff-only "$target"
      rm -rf -- .godot
      echo "Updated to $(git rev-parse --short HEAD); cache cleared. Open Godot."
      exit 0
    elif ! git merge-base --is-ancestor "$target" "$current"; then
      echo "Local history diverged; no files changed. Contact assistant."; exit 1
    elif [ "$wait_mode" -eq 0 ]; then
      echo "Local commit is newer than validated preview. No downgrade."; exit 1
    fi
  fi
  if [ "$SECONDS" -ge "$deadline" ]; then echo "No newer validated build in 30 minutes."; exit 0; fi
  sleep 60
done
if [ "$clean" -eq 1 ]; then
  if [ -n "$(git ls-files -- .godot)" ]; then echo "Tracked cache detected; refusing."; exit 1; fi
  rm -rf -- .godot
  echo "Cache cleared."
fi
echo "Already up to date. Open Godot."
