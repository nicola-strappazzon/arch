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
            height: 30
            color: config.textDefault
            readOnly: root.authenticating

            font {
                family: config.Font
                pixelSize: config.FontSize
                letterSpacing: isPasswordField ? 2 : 0
                bold: false
            }

            background: Rectangle {
                id: componentTextFieldBackground
                color: config.lineeditBgNormal
                border.color: config.lineeditBorderNormal
                border.width: 1
                radius: 2
                opacity: config.opacityDefault
            }

            palette {
                highlight: config.selectionBackground
                highlightedText: config.selectionText
            }

            states: [
                State {
                    name: "hovered"
                    when: componentTextField.hovered
                    PropertyChanges {
                        target: componentTextFieldBackground
                        border.color: config.lineeditBorderHovered
                    }
                },
                State {
                    name: "focused"
                    when: componentTextField.activeFocus
                    PropertyChanges {
                        target: componentTextFieldBackground
                        border.color: config.lineeditBorderFocused
                    }
                }
            ]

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
                color: config.textDefault
            }

            background: Rectangle {
                id: componentButtonBackground
                gradient: Gradient {
                    GradientStop { id: componentButtonGradientStop0; position: 0.0; color: config.buttonBgNormal }
                    GradientStop { id: componentButtonGradientStop1; position: 1.0; color: config.buttonBgNormal }
                }
                border.color: config.buttonBorderNormal
                border.width: 1
                radius: 2
                opacity: config.opacityDefault
            }

            states: [
                State {
                    name: "pressed"
                    when: componentButton.down
                    PropertyChanges {
                        target: componentButtonBackground
                        border.color: config.buttonBorderPressed
                        opacity: 1
                    }
                    PropertyChanges {
                        target: componentButtonGradientStop0
                        color: config.buttonBgPressed
                    }
                    PropertyChanges {
                        target: componentButtonGradientStop1
                        color: config.buttonBgPressed
                    }
                },
                State {
                    name: "hovered"
                    when: componentButton.hovered
                    PropertyChanges {
                        target: componentButtonGradientStop0
                        color: config.buttonBgHovered0
                    }
                    PropertyChanges {
                        target: componentButtonGradientStop1
                        color: config.buttonBgHovered1
                    }
                    PropertyChanges {
                        target: componentButtonBackground
                        border.color: config.lineeditBorderHovered
                    }
                },
                State {
                    name: "focused"
                    when: componentButton.activeFocus
                    PropertyChanges {
                        target: componentButtonBackground
                        border.color: config.lineeditBorderFocused
                    }
                },
                State {
                    name: "enabled"
                    when: componentButton.enabled
                    PropertyChanges {
                        target: componentButtonBackground
                    }
                    PropertyChanges {
                        target: componentButtonBackground
                    }
                }
            ]

            onClicked: {
                if (onAction) {
                    onAction();
                }
            }
        }
    }

    Rectangle {
        width: parent.width
        height: parent.height
        color: config.bgDark
        anchors.fill: parent
    }

    Rectangle {
        width: 300
        height: 192
        color: config.bgDefault
        border.color: config.buttonBorderFocused
        border.width: 2
        radius: 8
        anchors.centerIn: parent
        opacity: config.opacityPanel

        Column {
            spacing: 8
            anchors {
                verticalCenter: parent.verticalCenter
                horizontalCenter: parent.horizontalCenter
            }

            Loader {
                id: usernameInput
                sourceComponent: componentTextField
                onLoaded: {
                    item.placeholder = "username"
                    item.isPasswordField = false
                    item.onAction = function() { passwordInput.item.forceActiveFocus() }
                    item.forceActiveFocus();
                }
            }

            Row {
                spacing: 8

                Loader {
                    id: passwordInput
                    sourceComponent: componentTextField
                    onLoaded: {
                        item.width = 162
                        item.placeholder = "password"
                        item.isPasswordField = true
                        item.onAction = function() {
                            root.login()
                        }
                    }
                }

                Loader {
                    id: loginButton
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
                width: parent.width
                height: 30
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

            Row {
                spacing: 8
                anchors {
                    horizontalCenter: parent.horizontalCenter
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
