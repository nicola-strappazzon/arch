#!/usr/bin/env bash

for battery in /sys/class/power_supply/BAT*; do
  [ -r "$battery/status" ] || continue
  status=$(cat "$battery/status")

  now=$(cat "$battery/energy_now" 2>/dev/null || cat "$battery/charge_now" 2>/dev/null)
  full=$(cat "$battery/energy_full" 2>/dev/null || cat "$battery/charge_full" 2>/dev/null)
  rate=$(cat "$battery/power_now" 2>/dev/null || cat "$battery/current_now" 2>/dev/null)

  if [ "${full:-0}" -gt 0 ] && [ -n "$now" ]; then
    capacity=$(( (now * 100 + full / 2) / full ))
    [ "$capacity" -gt 100 ] && capacity=100
  else
    capacity=$(cat "$battery/capacity")
  fi

  if [ "$1" = "--percent" ]; then
    printf '%s%%\n' "$capacity"
  elif [ "$status" != "Discharging" ]; then
    printf '%s%% (Charging)\n' "$capacity"
  elif [ "${rate:-0}" -gt 0 ] && [ -n "$now" ]; then
    minutes=$(( now * 60 / rate ))
    printf '%s%% (%d h %02d min)\n' "$capacity" $(( minutes / 60 )) $(( minutes % 60 ))
  else
    printf '%s%%\n' "$capacity"
  fi
  exit 0
done
