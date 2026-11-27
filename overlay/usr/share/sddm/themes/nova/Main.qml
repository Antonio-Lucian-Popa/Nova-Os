// Nova OS login screen (SDDM)
import QtQuick 2.15
import QtQuick.Controls 2.15
import SddmComponents 2.0

Rectangle {
    id: root
    width: 1920; height: 1080
    color: "#07070d"

    property int sessionIndex: sessionModel.lastIndex
    readonly property color fg: "#e4e4ef"
    readonly property color dim: "#8a8aa3"
    readonly property color accent: "#a78bfa"

    TextConstants { id: textConstants }

    Connections {
        target: sddm
        function onLoginFailed() {
            message.text = "Wrong password. Try again."
            password.text = ""
            password.forceActiveFocus()
            shake.start()
        }
        function onLoginSucceeded() { message.text = "" }
    }

    Image {
        anchors.fill: parent
        source: config.background
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    Rectangle { anchors.fill: parent; color: "#07070d"; opacity: 0.30 }

    // ---------------------------------------------------------- clock
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.14
        spacing: 2
        Text {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            color: "#f3ecff"
            font.family: "Inter"; font.pixelSize: 104; font.weight: Font.Light
            text: Qt.formatTime(new Date(), "HH:mm")
        }
        Text {
            id: date
            anchors.horizontalCenter: parent.horizontalCenter
            color: "#b9b9d0"
            font.family: "Inter"; font.pixelSize: 20
            text: Qt.formatDate(new Date(), "dddd, d MMMM")
        }
    }
    Timer {
        interval: 1000; running: true; repeat: true
        onTriggered: {
            clock.text = Qt.formatTime(new Date(), "HH:mm")
            date.text = Qt.formatDate(new Date(), "dddd, d MMMM")
        }
    }

    // ---------------------------------------------------------- login card
    Rectangle {
        id: card
        width: 380
        height: form.implicitHeight + 56
        radius: 24
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 90
        color: "#d9101019"
        border.color: "#40a78bfa"
        border.width: 1

        SequentialAnimation {
            id: shake
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: -12; duration: 50 }
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: 12; duration: 70 }
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: -6; duration: 60 }
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: 0; duration: 50 }
        }

        Column {
            id: form
            anchors.centerIn: parent
            width: parent.width - 56
            spacing: 14

            Image {
                source: "logo.png"
                width: 64; height: 64
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Welcome to Nova"
                color: root.fg
                font.family: "Inter"; font.pixelSize: 18; font.weight: Font.DemiBold
            }

            TextField {
                id: user
                width: parent.width; height: 46
                text: userModel.lastUser
                placeholderText: "Username"
                placeholderTextColor: root.dim
                color: root.fg
                font.family: "Inter"; font.pixelSize: 15
                leftPadding: 16
                background: Rectangle {
                    radius: 14
                    color: "#1b1b2a"
                    border.width: 1
                    border.color: user.activeFocus ? root.accent : "#2c2c40"
                }
                KeyNavigation.tab: password
                onAccepted: password.forceActiveFocus()
            }

            TextField {
                id: password
                width: parent.width; height: 46
                echoMode: TextInput.Password
                placeholderText: "Password"
                placeholderTextColor: root.dim
                color: root.fg
                font.family: "Inter"; font.pixelSize: 15
                leftPadding: 16
                background: Rectangle {
                    radius: 14
                    color: "#1b1b2a"
                    border.width: 1
                    border.color: password.activeFocus ? root.accent : "#2c2c40"
                }
                KeyNavigation.tab: loginButton
                onAccepted: sddm.login(user.text, password.text, root.sessionIndex)
            }

            Rectangle {
                id: loginButton
                width: parent.width; height: 46; radius: 14
                activeFocusOnTab: true
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: mouse.containsMouse ? "#b79cff" : "#8b6cf0" }
                    GradientStop { position: 1.0; color: mouse.containsMouse ? "#6eeaff" : "#3fc6e6" }
                }
                Text {
                    anchors.centerIn: parent
                    text: "Sign in"
                    color: "#0b0b14"
                    font.family: "Inter"; font.pixelSize: 15; font.weight: Font.DemiBold
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sddm.login(user.text, password.text, root.sessionIndex)
                }
                Keys.onReturnPressed: sddm.login(user.text, password.text, root.sessionIndex)
            }

            Text {
                id: message
                anchors.horizontalCenter: parent.horizontalCenter
                color: "#ff5f87"
                font.family: "Inter"; font.pixelSize: 13
                text: ""
            }
        }
    }

    // ---------------------------------------------------------- footer
    Text {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 28
        text: "✦  Nova OS"
        color: root.dim
        font.family: "Inter"; font.pixelSize: 14
    }

    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 28
        spacing: 28
        Repeater {
            model: [
                { label: "Restart",   act: "reboot",   ok: sddm.canReboot },
                { label: "Shut down", act: "poweroff", ok: sddm.canPowerOff }
            ]
            Text {
                visible: modelData.ok
                text: modelData.label
                color: area.containsMouse ? root.fg : root.dim
                font.family: "Inter"; font.pixelSize: 14
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: modelData.act === "reboot" ? sddm.reboot() : sddm.powerOff()
                }
            }
        }
    }

    Component.onCompleted: {
        if (user.text === "") user.forceActiveFocus()
        else password.forceActiveFocus()
    }
}
