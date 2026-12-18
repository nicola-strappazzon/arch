#!/usr/bin/env bash
# Lock the session with the Quickshell lock screen (lock.qml, its own
# instance) and return only once the compositor has locked the session:
# swayidle's before-sleep and the launcher's Lock rely on that.
set -euo pipefail

config="$HOME/.config/quickshell/lock.qml"

# --no-duplicate: when it is already locked, nothing new starts.
quickshell --no-duplicate --daemonize --path "$config" > /dev/null 2>&1 || true

for _ in $(seq 100); do
  if [ "$(quickshell ipc --path "$config" call lock secure 2> /dev/null)" = "true" ]; then
    exit 0
  fi
  sleep 0.1
done

echo "lock.sh: the session did not lock." >&2
exit 1
