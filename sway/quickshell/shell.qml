import QtQuick
import Quickshell

ShellRoot {
  Loader { source: "bar.qml" }
  Loader { source: "launcher.qml" }
  Loader { source: "emoji-picker.qml" }
  Loader { source: "power-menu.qml" }
  Loader { source: "help-overlay.qml" }
  Loader { source: "calendar.qml" }
  Loader { source: "network.qml" }
  Loader { source: "battery.qml" }
  Loader { source: "polkit.qml" }
}
