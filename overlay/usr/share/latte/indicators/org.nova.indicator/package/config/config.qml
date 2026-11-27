import QtQuick 2.7
import QtQuick.Layouts 1.3
import org.kde.plasma.components 2.0 as PlasmaComponents

ColumnLayout {
    Layout.fillWidth: true
    PlasmaComponents.CheckBox {
        text: i18n("Glow behind the active app")
        checked: indicator.configuration.haloEnabled
        onClicked: indicator.configuration.haloEnabled = !indicator.configuration.haloEnabled
    }
}
