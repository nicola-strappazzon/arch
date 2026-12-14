// SDDM login theme. Colors, font and background come from theme.conf.
import QtQuick
import QtQuick.Controls
import QtQml.Models

Item {
    id: root

    width: 1920
    height: 1080

    // SDDM logs in with a session model index, not a session name.
    property int sessionIndex: -1
    property bool authenticating: false
    property string loginError: ""

    readonly property int fontSize: Number(config.FontSize)
    readonly property bool canLogin: sessionIndex >= 0 && !authenticating
        && username.text.length > 0 && password.text.length > 0
    readonly property bool sessionMissing: sessionIndex < 0
    readonly property string message: sessionMissing ? "Sway session unavailable"
        : authenticating ? "Signing in…"
        : loginError
    readonly property bool messageIsError: sessionMissing || loginError.length > 0

    function login() {
        if (!canLogin) return
        authenticating = true
        loginError = ""
        sddm.login(username.text, password.text, sessionIndex)
    }

    component LoginField: TextField {
        height: 38
        leftPadding: 10
        rightPadding: 10
        verticalAlignment: TextInput.AlignVCenter
        color: config.textDefault
        placeholderTextColor: config.textPlaceholder
        readOnly: root.authenticating
        font.family: config.Font
        font.pixelSize: root.fontSize
        palette.highlight: config.selectionBackground
        palette.highlightedText: config.selectionText
        background: Rectangle {
            color: config.lineeditBgNormal
            radius: 6
        }
    }

    component IconButton: Button {
        id: button
        width: 30
        height: 30
        hoverEnabled: true
        icon.color: down ? config.selectionText
            : hovered ? config.textHighlight
            : config.textDefault
        background: Rectangle {
            color: button.down ? config.buttonBgPressed : config.buttonBgNormal
            border.color: config.buttonBorderFocused
            border.width: button.activeFocus ? 1 : 0
            radius: 6
            opacity: button.enabled ? 1 : 0.5
        }
    }

    Instantiator {
        model: sessionModel
        delegate: QtObject {
            required property string file
            required property int index
            Component.onCompleted: {
                if (file.split("/").pop() === "sway.desktop") root.sessionIndex = index
            }
        }
    }

    // Shown until the wallpaper loads, or instead of it when it is missing.
    Rectangle {
        anchors.fill: parent
        color: config.bgDark
    }

    Image {
        anchors.fill: parent
        source: config.background
        fillMode: Image.PreserveAspectCrop
    }

    Rectangle {
        anchors.centerIn: parent
        width: 300
        // Grows only while there is a message to show.
        height: form.implicitHeight + 2 * form.anchors.margins
        Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        clip: true
        color: config.bgDefault
        border.color: config.buttonBorderFocused
        border.width: 2
        radius: 8
        opacity: config.opacityPanel

        Column {
            id: form
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 10

            LoginField {
                id: username
                width: parent.width
                placeholderText: "username"
                onAccepted: password.forceActiveFocus()
                Component.onCompleted: forceActiveFocus()
            }

            Row {
                width: parent.width
                spacing: 10

                LoginField {
                    id: password
                    width: parent.width - loginButton.width - parent.spacing
                    placeholderText: "password"
                    echoMode: TextInput.Password
                    font.letterSpacing: text.length > 0 ? 2 : 0
                    onAccepted: root.login()
                }

                IconButton {
                    id: loginButton
                    width: 38
                    height: 38
                    icon.source: "login.svg"
                    enabled: root.canLogin
                    onClicked: root.login()
                }
            }

            Text {
                visible: text.length > 0
                width: parent.width
                height: Math.max(30, implicitHeight)
                text: root.message
                color: root.messageIsError ? config.errorColor : config.textDefault
                font.family: config.Font
                font.pixelSize: root.fontSize
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap
            }
        }
    }

    Row {
        anchors { right: parent.right; bottom: parent.bottom; margins: 24 }
        spacing: 8

        Repeater {
            // can: the sddm property that allows the action.
            model: [
                { icon: "power.svg", can: "canPowerOff", action: "powerOff" },
                { icon: "reboot.svg", can: "canReboot", action: "reboot" },
                { icon: "sleep.svg", can: "canSuspend", action: "suspend" }
            ]

            IconButton {
                required property var modelData
                icon.source: modelData.icon
                enabled: sddm[modelData.can] && !root.authenticating
                onClicked: sddm[modelData.action]()
            }
        }
    }

    Connections {
        target: sddm

        function onLoginFailed() {
            root.authenticating = false
            root.loginError = "Login failed. Try again."
            password.clear()
            password.forceActiveFocus()
        }
    }
}
