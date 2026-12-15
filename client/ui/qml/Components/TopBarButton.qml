import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl

import Style 1.0

Button {
    id: root

    property string iconSource

    implicitWidth: 44
    implicitHeight: 44

    padding: 0
    opacity: root.enabled ? 1 : 0.4

    background: Rectangle {
        radius: 14
        color: root.down ? "#22222A" : "#18181D"
    }

    contentItem: Item {
        IconImage {
            anchors.centerIn: parent
            width: 20
            height: 20
            source: root.iconSource
            sourceSize: Qt.size(20, 20)
            rotation: AmneziaStyle.isMirroredIcon(root.iconSource) ? 180 : 0
            color: "#F4F4F5"
        }
    }
}
