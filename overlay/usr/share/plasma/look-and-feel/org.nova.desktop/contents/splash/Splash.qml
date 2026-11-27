// Nova Shell startup splash (shown after login while the desktop loads).
import QtQuick 2.15

Rectangle {
    id: root
    color: "#07070d"
    property int stage

    Image {
        id: logo
        source: "images/logo.png"
        width: 112; height: 112
        sourceSize.width: 224; sourceSize.height: 224
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -24
        opacity: 0
        OpacityAnimator on opacity { from: 0; to: 1; duration: 700; easing.type: Easing.OutCubic }
        SequentialAnimation on scale {
            loops: Animation.Infinite
            NumberAnimation { from: 1.0; to: 1.06; duration: 1400; easing.type: Easing.InOutSine }
            NumberAnimation { from: 1.06; to: 1.0; duration: 1400; easing.type: Easing.InOutSine }
        }
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: logo.bottom
        anchors.topMargin: 36
        spacing: 12
        Repeater {
            model: 5
            Rectangle {
                width: 7; height: 7; radius: 3.5
                color: "#c9b3ff"
                opacity: 0.2
                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    PauseAnimation { duration: index * 140 }
                    NumberAnimation { from: 0.2; to: 1; duration: 420; easing.type: Easing.InOutQuad }
                    NumberAnimation { from: 1; to: 0.2; duration: 420; easing.type: Easing.InOutQuad }
                    PauseAnimation { duration: (4 - index) * 140 }
                }
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 48
        text: "N O V A"
        color: "#6f6f8f"
        font.family: "Inter"
        font.pixelSize: 13
        font.letterSpacing: 4
    }
}
