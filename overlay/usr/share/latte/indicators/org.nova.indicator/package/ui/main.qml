/*
    Nova OS dock indicator.
    Running app  -> short glowing capsule (violet -> cyan)
    Active app   -> long capsule + soft halo behind the icon
    Minimized    -> dimmed capsule
    Attention    -> pink/amber pulsing capsule
*/
import QtQuick 2.15
import QtGraphicalEffects 1.0

import org.kde.plasma.core 2.0 as PlasmaCore
import org.kde.latte.components 1.0 as LatteComponents

LatteComponents.IndicatorItem {
    id: root

    enabledForApplets: false
    lengthPadding: 0.12
    backgroundCornerMargin: 1.00

    readonly property bool cfgReady: indicator && indicator.configuration
    readonly property bool haloEnabled: !cfgReady || indicator.configuration.haloEnabled === undefined
                                        || indicator.configuration.haloEnabled
    readonly property bool running: indicator.isTask && !indicator.isLauncher && !indicator.isEmptySpace
    readonly property bool active: indicator.isActive || indicator.hasActive
    readonly property int icon: Math.max(16, indicator.currentIconSize)
    readonly property int edge: indicator.screenEdgeMargin

    readonly property color c1: indicator.inAttention ? "#ff5f87" : "#c3a0ff"
    readonly property color c2: indicator.inAttention ? "#ffd75f" : "#5ee7ff"

    // ------------------------------------------------------------ halo (behind icon)
    RadialGradient {
        id: halo
        width: root.icon * 1.5
        height: width
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -root.edge / 2
        visible: root.haloEnabled && opacity > 0
        opacity: root.running && root.active ? 0.55 : (indicator.isHovered ? 0.22 : 0)
        Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#a78bfa" }
            GradientStop { position: 0.35; color: "#55a78bfa" }
            GradientStop { position: 0.5; color: "#00a78bfa" }
        }
    }

    // ------------------------------------------------------------ capsule
    Item {
        id: track
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.edge + Math.max(2, Math.round(root.icon * 0.05))
        height: capsule.height + 12

        RectangularGlow {
            anchors.fill: capsule
            glowRadius: 5
            spread: 0.25
            cornerRadius: capsule.radius + glowRadius
            color: root.active ? root.c1 : root.c2
            opacity: capsule.opacity * (root.active ? 0.85 : 0.4)
        }

        Rectangle {
            id: capsule
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6
            height: Math.max(3, Math.round(root.icon * 0.075))
            radius: height / 2
            width: !root.running ? 0 : (root.active ? root.icon * 0.5 : root.icon * 0.16)
            opacity: !root.running ? 0 : (indicator.isMinimized ? 0.4 : 1)
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: root.c1 }
                GradientStop { position: 1.0; color: root.c2 }
            }
            Behavior on width { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
            Behavior on opacity { NumberAnimation { duration: 220 } }

            SequentialAnimation on scale {
                running: indicator.inAttention
                loops: Animation.Infinite
                NumberAnimation { from: 1.0; to: 1.6; duration: 420; easing.type: Easing.InOutQuad }
                NumberAnimation { from: 1.6; to: 1.0; duration: 420; easing.type: Easing.InOutQuad }
            }
        }
    }
}
