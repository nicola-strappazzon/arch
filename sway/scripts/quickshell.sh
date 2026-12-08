#!/usr/bin/env bash

pkill -x quickshell 2>/dev/null || true
exec quickshell
