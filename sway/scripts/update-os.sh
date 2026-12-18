#!/usr/bin/env bash
# Update the system: repository and AUR packages (through yay when it is
# installed, plain pacman otherwise), then mise tools, stopping at the first
# step that fails. `update-os.sh check` prints how many updates each source has.
#
# The same script serves the terminal (`update-os`) and the launcher's Update
# tab. Without a terminal it asks for the password through pkexec and the
# Quickshell polkit agent instead of sudo, and writes a plain log to
# $XDG_RUNTIME_DIR/update-os.log, which the tab follows.
set -euo pipefail

has() { command -v "$1" > /dev/null; }

# Run a command as is in a terminal. For the launcher's log, run it in a
# pseudo-terminal instead: pacman then writes each line as it happens rather
# than in buffered chunks, which the tab's progress bar follows. Strip the
# cursor escapes and carriage returns the pseudo-terminal adds.
live() {
  if [ -t 0 ]; then
    "$@"
  else
    script --quiet --return --flush --command "$(printf '%q ' "$@")" /dev/null < /dev/null \
      | sed -u -e 's/\x1b\[[0-9;?]*[A-Za-z]//g' -e 's/\r//g'
  fi
}

# Count the non-empty lines a command prints; 0 when it fails or prints none.
count() { "$@" 2> /dev/null | grep -c . || true; }

check() {
  local pacman=0 aur=0 mise=0
  has checkupdates && pacman=$(count checkupdates)
  has yay && aur=$(count yay -Qua)
  # One "latest": key per outdated tool in the JSON.
  has mise && mise=$(mise outdated --json 2> /dev/null | grep -o '"latest":' | grep -c . || true)
  printf 'pacman %s\naur %s\nmise %s\n' "$pacman" "$aur" "$mise"
}

update() {
  local plain=()
  local yay_sudo=()
  local sudo=sudo
  local runtime="${XDG_RUNTIME_DIR:-/run/user/$UID}"

  # One update at a time, from the terminal or the launcher.
  exec 9> "$runtime/update-os.lock"
  if ! flock -n 9; then
    echo "update-os: an update is already running." >&2
    exit 1
  fi

  if [ ! -t 0 ]; then
    # The launcher follows this log rather than a pipe, so the update does
    # not die with Quickshell (a crash after a Qt update, a restart).
    exec > "$runtime/update-os.log" 2>&1
    export NO_COLOR=1
    plain=(--color never --noprogressbar)
    # yay calls pacman several times from its own process: the polkit rule
    # keeps the authorization for that process, so the password is asked once.
    yay_sudo=(--sudo pkexec)
    sudo=pkexec
  fi

  # The launcher reads these markers to know whether the update finished.
  echo "==> Update started."
  trap 'code=$?; [ "$code" -eq 0 ] || echo "==> Failed (exit code $code)."' EXIT

  if has yay; then
    echo "==> Update packages (pacman and AUR)."
    live yay -Syu --noconfirm --answerclean None --answerdiff None "${yay_sudo[@]}" "${plain[@]}"
  else
    echo "==> Update packages (pacman)."
    live "$sudo" pacman -Syu --noconfirm "${plain[@]}"
  fi

  if has mise; then
    echo "==> Update mise tools."
    mise upgrade --yes
  fi

  # The running kernel's modules are gone once a new kernel is installed.
  if [ ! -d "/usr/lib/modules/$(uname -r)" ]; then
    echo "==> Reboot recommended: the kernel was updated."
  fi

  echo "==> Done."
}

case "${1:-}" in
  check) check ;;
  "") update ;;
  *) echo "Usage: ${0##*/} [check]" >&2; exit 2 ;;
esac
