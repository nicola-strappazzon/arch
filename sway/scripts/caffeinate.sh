#!/usr/bin/env bash

# This file is sourced from /etc/profile.d by login shells.
[ -n "${BASH_VERSION:-}" ] || return 0

caffeinate() (
    set -euo pipefail

    local window window_id previous_mode
    window=$(swaymsg -r -t get_tree | jq -er '
        first(.. | objects | select(.focused? == true and (.app_id != null or .window != null)))
        | [.id, (.idle_inhibitors.user // "none")] | @tsv
    ') || {
        echo "Run caffeinate from a terminal window inside Sway." >&2
        return 1
    }
    IFS=$'\t' read -r window_id previous_mode <<< "$window"

    trap 'swaymsg "[con_id=$window_id] inhibit_idle $previous_mode" > /dev/null 2>&1 || true' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
    trap 'exit 129' HUP

    swaymsg "[con_id=$window_id] inhibit_idle open" > /dev/null
    echo "Keeping the session awake and unlocked. Press Ctrl+C to stop."
    systemd-inhibit --what=sleep --mode=block --why="caffeinate" \
        bash -c 'trap "exit 0" INT; sleep infinity'
)
