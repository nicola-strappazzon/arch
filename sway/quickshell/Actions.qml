pragma Singleton

import QtQuick
import Quickshell

// Requests between parts of the shell, so the bar opens the launcher or the
// calendar without going through `quickshell ipc` (a process per click).
// sway's key bindings still use the IPC handlers.
Singleton {
  signal launcher(string tab)
  signal calendar()
}
