#!/usr/bin/env bash

for battery in /sys/class/power_supply/BAT*; do
  [ -r "$battery/status" ] || continue
  status=$(cat "$battery/status")

  now=$(cat "$battery/energy_now" 2>/dev/null || cat "$battery/charge_now" 2>/dev/null)
  full=$(cat "$battery/energy_full" 2>/dev/null || cat "$battery/charge_full" 2>/dev/null)
  rate=$(cat "$battery/power_now" 2>/dev/null || cat "$battery/current_now" 2>/dev/null)

  # The firmware's own percentage. Computing it from charge_now / charge_full
  # reads ~100% during the slow top-off phase (MacBook Air: 6617000 / 6629000
  # while the firmware says 94%), which made the time until full drop to 0.
  capacity=$(cat "$battery/capacity" 2>/dev/null)
  if [ -z "$capacity" ] && [ "${full:-0}" -gt 0 ] && [ -n "$now" ]; then
    capacity=$(( (now * 100 + full / 2) / full ))
  fi
  [ "${capacity:-0}" -gt 100 ] && capacity=100

  if [ "$1" = "--details" ]; then
    minutes=-1
    if [ "${rate:-0}" -gt 0 ] && [ -n "$now" ]; then
      if [ "$status" = "Discharging" ]; then
        minutes=$(( now * 60 / rate ))
      elif [ "$status" = "Charging" ] && [ "${full:-0}" -gt 0 ] && [ "$capacity" -lt 100 ]; then
        minutes=$(( (100 - capacity) * full * 60 / (100 * rate) ))
        [ "$minutes" -lt 1 ] && minutes=1
      fi
    fi
    printf '%s\t%s\t%s\n' "$capacity" "$status" "$minutes"
  elif [ "$1" = "--percent" ]; then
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
