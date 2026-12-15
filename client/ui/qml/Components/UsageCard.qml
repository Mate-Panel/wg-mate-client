import QtQuick
import QtQuick.Layouts

import Style 1.0

Rectangle {
    id: root

    property string usedText
    property string quotaText
    property string remainingText
    property int usagePercent: -1

    Layout.fillWidth: true
    Layout.preferredHeight: usageColumn.implicitHeight + 36

    radius: 20
    color: "#16161B"
    border.color: "#23232B"

    ColumnLayout {
        id: usageColumn

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 18
        spacing: 12

        RowLayout {
            Layout.fillWidth: true

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignLeft
                text: qsTr("Data usage")
                color: "#A1A1AA"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }

            Text {
                visible: root.usagePercent >= 0
                text: Number(root.usagePercent).toLocaleString(Qt.locale(AmneziaStyle.isRightToLeft ? "fa_IR" : "en_US"), "f", 0) + "%"
                color: "#8B8B94"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 12
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                text: root.usedText
                color: "#F4F4F5"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 26
                font.weight: Font.ExtraBold
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignLeft
                text: root.quotaText === "" ? qsTr("of unlimited") : qsTr("of %1").arg(root.quotaText)
                color: "#A1A1AA"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 14
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 8
            visible: root.usagePercent >= 0
            radius: 4
            color: "#26262E"

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width * Math.max(root.usagePercent, 2) / 100
                radius: 4
                color: "#FB923C"
            }
        }

        Text {
            Layout.fillWidth: true
            visible: root.remainingText !== ""
            horizontalAlignment: Text.AlignLeft
            text: qsTr("%1 remaining").arg(root.remainingText)
            color: "#8B8B94"
            font.family: AmneziaStyle.fontFamily
            font.pixelSize: 12
        }
    }
}
