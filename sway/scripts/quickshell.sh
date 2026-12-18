#!/usr/bin/env bash

# Only the main shell: the lock screen and the calculator are instances of
# their own, and killing the lock would leave the session locked without it.
quickshell kill > /dev/null 2>&1 || true
exec quickshell
