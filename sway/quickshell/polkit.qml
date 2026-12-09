import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Polkit
import Quickshell.Wayland

PanelWindow {
  id: root
  readonly property var flow: agent.flow
  property string failure: ""
  readonly property bool canSubmit: flow !== null && flow.isResponseRequired && response.text.length > 0

  visible: flow !== null && !flow.isCompleted && !flow.isCancelled
  anchors { top: true; bottom: true; left: true; right: true }
  color: "#99002b36"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

  function focusResponse() {
    Qt.callLater(function() {
      if (root.flow && root.flow.isResponseRequired) response.forceActiveFocus()
    })
  }

  function submit() {
    if (!canSubmit) return
    var value = response.text
    response.text = ""
    flow.submit(value)
  }

  function cancel() {
    response.text = ""
    if (flow) flow.cancelAuthenticationRequest()
  }

  onFlowChanged: {
    response.text = ""
    failure = ""
    focusResponse()
  }

  PolkitAgent { id: agent }

  Connections {
    target: root.flow
    function onIsResponseRequiredChanged() {
      response.text = ""
      root.focusResponse()
    }
    function onAuthenticationFailed() {
      response.text = ""
      root.failure = "Authentication failed. Try again."
      root.focusResponse()
    }
  }

  IpcHandler {
    target: "polkit"
    function registered(): bool { return agent.isRegistered }
    function active(): bool { return root.visible }
    function cancel(): void { root.cancel() }
  }

  component ActionButton: Rectangle {
    property string label
    property bool primary: false
    signal activated()
    implicitWidth: 130
    implicitHeight: 36
    radius: 6
    activeFocusOnTab: true
    color: primary ? "#268bd2" : "#073642"
    opacity: enabled ? 1 : 0.45
    border.width: activeFocus || mouse.containsMouse ? 1 : 0
    border.color: "#93a1a1"
    Keys.onReturnPressed: activated()
    Keys.onSpacePressed: activated()
    Keys.onEscapePressed: root.cancel()

    Text {
      anchors.centerIn: parent
      text: parent.label
      textFormat: Text.PlainText
      color: parent.primary ? "#002b36" : "#839496"
      font.family: "JetBrainsMono Nerd Font"
      font.pixelSize: 14
    }

    MouseArea {
      id: mouse
      anchors.fill: parent
      hoverEnabled: true
      onClicked: parent.activated()
    }
  }

  Rectangle {
    id: dialog
    width: Math.min(500, root.width - 40)
    height: content.implicitHeight + 36
    anchors.centerIn: parent
    color: "#002b36"
    border.color: "#268bd2"
    border.width: 2
    radius: 8
    focus: true
    Keys.onEscapePressed: root.cancel()

    Column {
      id: content
      anchors { left: parent.left; right: parent.right; top: parent.top; margins: 18 }
      spacing: 12

      Text {
        text: "Authentication required"
        color: "#268bd2"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 18
        font.bold: true
      }

      Text {
        width: parent.width
        text: root.flow ? root.flow.message : ""
        textFormat: Text.PlainText
        color: "#839496"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 14
        wrapMode: Text.WordWrap
      }

      Repeater {
        model: root.flow ? root.flow.identities : []

        delegate: Rectangle {
          required property var modelData
          readonly property bool selected: root.flow !== null && root.flow.selectedIdentity === modelData
          width: content.width
          height: 32
          radius: 4
          color: selected ? "#073642" : "transparent"
          activeFocusOnTab: true

          function selectIdentity() {
            if (root.flow) root.flow.selectedIdentity = modelData
            root.failure = ""
            response.text = ""
            root.focusResponse()
          }

          Keys.onReturnPressed: selectIdentity()
          Keys.onSpacePressed: selectIdentity()
          Keys.onEscapePressed: root.cancel()

          Text {
            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
            text: (parent.selected ? "●  " : "○  ") + (modelData.displayName || modelData.string)
            textFormat: Text.PlainText
            color: parent.selected || parent.activeFocus ? "#268bd2" : "#839496"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 14
          }

          MouseArea { anchors.fill: parent; onClicked: parent.selectIdentity() }
        }
      }

      Text {
        width: parent.width
        text: root.flow && root.flow.isResponseRequired ? root.flow.inputPrompt : "Authenticating…"
        textFormat: Text.PlainText
        color: "#839496"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 13
        wrapMode: Text.WordWrap
      }

      TextInput {
        id: response
        width: parent.width
        height: 38
        enabled: root.flow !== null && root.flow.isResponseRequired
        echoMode: root.flow && root.flow.responseVisible ? TextInput.Normal : TextInput.Password
        color: "#839496"
        selectionColor: "#268bd2"
        selectedTextColor: "#002b36"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 14
        font.letterSpacing: echoMode === TextInput.Password && text.length > 0 ? 2 : 0
        leftPadding: 10
        rightPadding: 10
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        Keys.onReturnPressed: root.submit()
        Keys.onEscapePressed: root.cancel()

        Rectangle { anchors.fill: parent; z: -1; color: "#073642"; radius: 6 }
      }

      Text {
        width: parent.width
        text: root.flow && root.flow.supplementaryMessage ? root.flow.supplementaryMessage : root.failure
        visible: text.length > 0
        textFormat: Text.PlainText
        color: root.failure || (root.flow && root.flow.supplementaryIsError) ? "#dc322f" : "#839496"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 13
        wrapMode: Text.WordWrap
      }

      Row {
        anchors.right: parent.right
        spacing: 10
        ActionButton { label: "Cancel"; onActivated: root.cancel() }
        ActionButton { label: "Authenticate"; primary: true; enabled: root.canSubmit; onActivated: root.submit() }
      }
    }
  }
}
