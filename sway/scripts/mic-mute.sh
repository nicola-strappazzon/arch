#!/bin/bash

for _ in $(seq 1 20); do
  if wpctl inspect @DEFAULT_AUDIO_SOURCE@ &> /dev/null; then
    wpctl set-mute @DEFAULT_AUDIO_SOURCE@ 1
    exit 0
  fi
  sleep 0.5
done

exit 1
