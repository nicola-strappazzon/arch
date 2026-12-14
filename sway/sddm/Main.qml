import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQml.Models 2.15

Item {
    id: root
    property int sessionIndex: -1
    property bool authenticating: false
    property string loginError: ""

    function login() {
        if (authenticating || sessionIndex < 0 || !usernameInput.item
                || !passwordInput.item || !usernameInput.item.text.length
                || !passwordInput.item.text.length) return
        authenticating = true
        loginError = ""
        sddm.login(usernameInput.item.text, passwordInput.item.text, sessionIndex)
    }

    // SDDM expects a session model index, not a session name.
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

    width: 1920
    height: 1080

    Component {
        id: componentTextField

        TextField {
            property string placeholder: ""
            property int fieldWidth: 200
            property bool isPasswordField: false
            property var onAction: null

            id: componentTextField
            echoMode: isPasswordField ? TextInput.Password : TextInput.Normal
            placeholderText: placeholder
            placeholderTextColor: config.textPlaceholder
            renderType: Text.NativeRendering
            horizontalAlignment: Text.AlignHLeft
            width: fieldWidth
            height: 38
            leftPadding: 10
            rightPadding: 10
            verticalAlignment: TextInput.AlignVCenter
            color: config.textDefault
            readOnly: root.authenticating

            font {
                family: config.Font
                pixelSize: config.FontSize
                letterSpacing: isPasswordField && text.length > 0 ? 2 : 0
                bold: false
            }

            background: Rectangle {
                color: config.lineeditBgNormal
                radius: 6
            }

            palette {
                highlight: config.selectionBackground
                highlightedText: config.selectionText
            }

            onAccepted: {
                if (onAction) {
                    onAction();
                }
            }
        }
    }

    Component {
        id: componentButton

        Button {
            property string iconSource: ""
            property bool isEnabled: true
            property var onAction: null

            id: componentButton
            width: 30
            height: 30
            enabled: isEnabled
            hoverEnabled: true
            icon {
                source: iconSource
                color: componentButton.down ? config.selectionText
                    : componentButton.hovered ? config.textHighlight : config.textDefault
            }

            background: Rectangle {
                color: componentButton.down ? config.buttonBgPressed : config.buttonBgNormal
                border.color: config.buttonBorderFocused
                border.width: componentButton.activeFocus ? 1 : 0
                radius: 6
                opacity: componentButton.enabled ? 1 : 0.5
            }

            onClicked: {
                if (onAction) {
                    onAction();
                }
            }
        }
    }

    // Shown until the wallpaper loads, or instead of it when it is missing.
    Rectangle {
        width: parent.width
        height: parent.height
        color: config.bgDark
        anchors.fill: parent
    }

    Image {
        anchors.fill: parent
        source: config.background
        fillMode: Image.PreserveAspectCrop
    }

    Rectangle {
        width: 300
        // Grows only while there is a message to show.
        height: loginForm.implicitHeight + 28
        Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        clip: true
        color: config.bgDefault
        border.color: config.buttonBorderFocused
        border.width: 2
        radius: 8
        anchors.centerIn: parent
        opacity: config.opacityPanel

        Column {
            id: loginForm
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 10

            Loader {
                id: usernameInput
                width: parent.width
                sourceComponent: componentTextField
                onLoaded: {
                    item.placeholder = "username"
                    item.isPasswordField = false
                    item.onAction = function() { passwordInput.item.forceActiveFocus() }
                    item.forceActiveFocus();
                }
            }

            Row {
                width: parent.width
                spacing: 10

                Loader {
                    id: passwordInput
                    width: parent.width - loginButton.width - parent.spacing
                    sourceComponent: componentTextField
                    onLoaded: {
                        item.placeholder = "password"
                        item.isPasswordField = true
                        item.onAction = function() {
                            root.login()
                        }
                    }
                }

                Loader {
                    id: loginButton
                    width: 38
                    height: 38
                    sourceComponent: componentButton
                    onLoaded: {
                        item.iconSource = "login.svg"
                        item.isEnabled = Qt.binding(function() {
                            return root.sessionIndex >= 0 && !root.authenticating
                                && usernameInput.item && usernameInput.item.text.length > 0
                                && passwordInput.item && passwordInput.item.text.length > 0
                        })
                        item.onAction = function() {
                            root.login()
                        }
                    }
                }
            }

            Text {
                visible: text.length > 0
                width: parent.width
                height: Math.max(30, implicitHeight)
                text: root.sessionIndex < 0 ? "Sway session unavailable"
                    : root.authenticating ? "Signing in…"
                    : root.loginError
                color: root.loginError || root.sessionIndex < 0
                    ? config.errorColor : config.textDefault
                font.family: config.Font
                font.pixelSize: config.FontSize
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap
            }
        }
    }

    Row {
        spacing: 8
        anchors {
            right: parent.right
            bottom: parent.bottom
            margins: 24
        }

        Loader {
            id: powerButton
            sourceComponent: componentButton
            onLoaded: {
                item.iconSource = "power.svg"
                item.isEnabled = Qt.binding(function() { return sddm.canPowerOff && !root.authenticating })
                item.onAction = function() {
                    sddm.powerOff()
                }
            }
        }

        Loader {
            id: rebootButton
            sourceComponent: componentButton
            onLoaded: {
                item.iconSource = "reboot.svg"
                item.isEnabled = Qt.binding(function() { return sddm.canReboot && !root.authenticating })
                item.onAction = function() {
                    sddm.reboot()
                }
            }
        }

        Loader {
            id: sleepButton
            sourceComponent: componentButton
            onLoaded: {
                item.iconSource = "sleep.svg"
                item.isEnabled = Qt.binding(function() { return sddm.canSuspend && !root.authenticating })
                item.onAction = function() {
                    sddm.suspend()
                }
            }
        }
    }

    Connections {
        target: sddm

        function onLoginFailed() {
            root.authenticating = false
            root.loginError = "Login failed. Try again."
            passwordInput.item.text = ""
            passwordInput.item.forceActiveFocus()
        }
    }
}
