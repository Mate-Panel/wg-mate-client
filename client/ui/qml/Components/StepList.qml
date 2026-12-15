import QtQuick
import QtQuick.Layouts

import Style 1.0

SettingsGroup {
    id: root

    property var steps: []

    Repeater {
        model: root.steps

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Layout.topMargin: 14
            Layout.bottomMargin: 14

            spacing: 14

            Rectangle {
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                radius: 14
                color: "#2B1F16"

                Text {
                    anchors.centerIn: parent
                    text: AmneziaStyle.isRightToLeft ? "۱۲۳"[index] : index + 1
                    color: "#FDBA74"
                    font.family: AmneziaStyle.fontFamily
                    font.pixelSize: 14
                    font.weight: Font.Bold
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                horizontalAlignment: Text.AlignLeft
                wrapMode: Text.WordWrap
                lineHeight: 1.25
                text: modelData
                color: "#F4F4F5"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 15
            }
        }
    }
}
