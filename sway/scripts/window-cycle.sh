#!/usr/bin/env bash
set -euo pipefail

scope=${1:-all}
direction=${2:-next}

if [ "$(qs ipc call launcher isOpen 2>/dev/null || true)" = "true" ]; then
  exit 0
fi

target=$(swaymsg -r -t get_tree | jq -r --arg scope "$scope" --arg direction "$direction" '
  def windows:
    if .type == "workspace" and .name == "__i3_scratch" then empty
    elif .app_id != null or .window != null then .
    else (.nodes[]?, .floating_nodes[]?) | windows
    end;

  def active_window:
    if .app_id != null or .window != null then .id
    else .focus[0] as $active
      | (.nodes[]?, .floating_nodes[]?)
      | select(.id == $active) | active_window
    end;

  def application:
    .app_id // .window_properties.class // .window_properties.instance // (.id | tostring);

  . as $tree
  | [windows] | sort_by(.id) as $windows
  | ([$tree | .. | objects | select(.focused? == true) | active_window][0] // null) as $current
  | ([$windows[] | select(.id == $current) | application][0] // null) as $application
  | [$windows[] | select($scope == "all" or application == $application)]
  | if length == 0 then empty
    else
      (map(.id) | index($current)) as $index
      | (if $direction == "prev" then
           if $index == null then length - 1 else ($index - 1 + length) % length end
         else
           if $index == null then 0 else ($index + 1) % length end
         end) as $next
      | .[$next].id
    end
')

if [ -n "$target" ]; then
  swaymsg "[con_id=$target] focus" > /dev/null
fi
