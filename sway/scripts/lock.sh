#!/usr/bin/env bash
set -euo pipefail

# Keep one cursor-restoration watcher for the active lock.
exec 9> "${XDG_RUNTIME_DIR:-/run/user/$UID}/swaylock-cursor.lock"
flock -n 9 || exit 0

cursor_theme=${XCURSOR_THEME:-default}
cursor_size=${XCURSOR_SIZE:-24}

restore_cursor() {
  swaymsg seat '*' xcursor_theme "$cursor_theme" "$cursor_size" > /dev/null
}

trap restore_cursor EXIT
swaymsg seat '*' xcursor_theme arch-hidden "$cursor_size" > /dev/null
# Returns only once the compositor has locked the session, including before sleep.
swaylock -f
pid=$(pgrep -n -u "$UID" -x swaylock)

(
  trap restore_cursor EXIT
  pidwait -p "$pid" || true
) < /dev/null > /dev/null 2>&1 &
trap - EXIT
