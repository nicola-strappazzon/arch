import QtQuick
import Quickshell

ShellRoot {
  // Hide the "Config reloaded" popup; the one for a failed reload still shows.
  Connections {
    target: Quickshell
    function onReloadCompleted() { Quickshell.inhibitReloadPopup() }
  }

  Loader { source: "bar.qml" }
  Loader { source: "launcher.qml" }
  Loader { source: "emoji-picker.qml" }
  Loader { source: "calendar.qml" }
  Loader { source: "polkit.qml" }
  Loader { source: "screensaver.qml" }
}
