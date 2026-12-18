import QtQuick

// Launcher tab: how many updates there are, the log of the running update,
// and a button that runs update-os.sh (pacman, AUR and mise, in that order).
Item {
  id: root
  implicitHeight: 460
  signal dismissed()

  readonly property bool busy: Updater.running || Updater.checking

  function activate() {
    // A finished update's log is not kept: the tab starts clean when no
    // update is running. The whole log stays in $XDG_RUNTIME_DIR/update-os.log.
    Updater.reset()
    Updater.check()
    Qt.callLater(function() { button.forceActiveFocus() })
  }

  function status() {
    if (Updater.running) {
      var count = Updater.countable && Updater.steps > 0 ? " " + Updater.done + "/" + Updater.steps : ""
      return Updater.phase + count + "…"
    }
    if (Updater.exitCode > 0) return "Update failed (exit code " + Updater.exitCode + "). See the log below."
    if (Updater.checking || !Updater.checked) return "Checking for updates…"
    var reboot = Updater.rebootRecommended ? " Reboot recommended." : ""
    if (Updater.total === 0) return "Your system is up to date." + reboot
    var sources = []
    if (Updater.pacman > 0) sources.push(Updater.pacman + " pacman")
    if (Updater.aur > 0) sources.push(Updater.aur + " AUR")
    if (Updater.mise > 0) sources.push(Updater.mise + " mise")
    return Updater.total + (Updater.total === 1 ? " update" : " updates") + " available (" + sources.join(" · ") + ")." + reboot
  }

  Text {
    id: header
    anchors { left: parent.left; right: parent.right; top: parent.top }
    text: root.status()
    color: Updater.exitCode > 0 ? Theme.red : Theme.base1
    font.family: Theme.font
    font.pixelSize: 15
    elide: Text.ElideRight
  }

  // Thin bar under the message: packages done while downloading and
  // installing, a pulse for steps that cannot be counted, and an empty
  // track when no update is running.
  Rectangle {
    id: bar
    anchors { left: parent.left; right: parent.right; top: header.bottom; topMargin: 10 }
    height: 4
    radius: 2
    color: Theme.base02

    Rectangle {
      visible: Updater.running
      readonly property bool counted: Updater.countable && Updater.steps > 0
      height: parent.height
      radius: parent.radius
      color: Theme.blue
      width: counted ? parent.width * Updater.done / Updater.steps : parent.width * 0.2
      x: counted ? 0 : bar.pulse * (parent.width - width)
      Behavior on width { NumberAnimation { duration: 200 } }
    }

    property real pulse: 0
    SequentialAnimation on pulse {
      running: Updater.running
      loops: Animation.Infinite
      NumberAnimation { from: 0; to: 1; duration: 1200; easing.type: Easing.InOutSine }
      NumberAnimation { from: 1; to: 0; duration: 1200; easing.type: Easing.InOutSine }
    }
  }

  Rectangle {
    id: terminal
    anchors { left: parent.left; right: parent.right; top: bar.bottom; topMargin: 10; bottom: button.top; bottomMargin: 12 }
    color: Theme.terminal
    radius: 5

    Flickable {
      id: scroller
      anchors { fill: parent; margins: 10 }
      contentWidth: width
      contentHeight: log.paintedHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds

      // Follow the log while it grows, unless scrolled up to read it.
      property bool follow: true
      onMovementEnded: follow = contentY >= contentHeight - height - 4
      onContentHeightChanged: if (follow) contentY = Math.max(0, contentHeight - height)

      TextEdit {
        id: log
        width: scroller.width
        readOnly: true
        selectByMouse: true
        wrapMode: TextEdit.WrapAnywhere
        text: Updater.log
        color: Theme.base0
        selectionColor: Theme.blue
        selectedTextColor: Theme.base03
        font.family: Theme.font
        font.pixelSize: 12
      }
    }

    Text {
      anchors.centerIn: parent
      visible: Updater.log.length === 0
      text: "The update log will show here."
      color: Theme.base01
      font.family: Theme.font
      font.pixelSize: 12
    }
  }

  Rectangle {
    id: button
    anchors { right: parent.right; bottom: parent.bottom }
    width: buttonLabel.implicitWidth + 40
    height: 36
    radius: 5
    // Only when there is something to update; a failed update can be run again.
    readonly property bool available: !root.busy && Updater.checked && Updater.total > 0
    color: !available ? Theme.base02 : (activeFocus || buttonArea.containsMouse ? Theme.blue : Theme.base02)
    border.color: available ? Theme.blue : Theme.base02
    border.width: 1

    Keys.onReturnPressed: if (available) Updater.update()
    Keys.onEnterPressed: if (available) Updater.update()

    Text {
      id: buttonLabel
      anchors.centerIn: parent
      text: Updater.running ? "Updating…" : "Update"
      color: !button.available ? Theme.base01 : (button.activeFocus || buttonArea.containsMouse ? Theme.base03 : Theme.blue)
      font.family: Theme.font
      font.pixelSize: 14
    }

    MouseArea {
      id: buttonArea
      anchors.fill: parent
      hoverEnabled: true
      onClicked: if (button.available) Updater.update()
    }
  }
}
