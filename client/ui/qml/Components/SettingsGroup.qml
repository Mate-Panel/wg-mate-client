import QtQuick
import QtQuick.Layouts

import Style 1.0

ColumnLayout {
    id: root

    property string title
    default property alias rows: column.data

    Layout.fillWidth: true
    spacing: 8

    Text {
        Layout.fillWidth: true
        Layout.leftMargin: 4
        Layout.rightMargin: 4
        visible: root.title !== ""
        horizontalAlignment: Text.AlignLeft
        text: root.title
        color: "#A1A1AA"
        font.family: AmneziaStyle.fontFamily
        font.pixelSize: 13
        font.weight: Font.DemiBold
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: column.implicitHeight
        radius: 20
        color: "#16161B"
        border.color: "#23232B"

        ColumnLayout {
            id: column

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 0
        }
    }
}
