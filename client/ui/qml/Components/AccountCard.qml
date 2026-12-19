import QtQuick
import QtQuick.Layouts

import Style 1.0

Rectangle {
    id: root

    property string title
    property string subtitle
    property string status

    Layout.fillWidth: true
    Layout.preferredHeight: 88

    radius: 20
    color: "#16161B"
    border.color: "#23232B"

    RowLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 14

        Rectangle {
            Layout.preferredWidth: 52
            Layout.preferredHeight: 52
            radius: 16
            color: "#24FB923C"

            Text {
                anchors.centerIn: parent
                text: AmneziaStyle.initial(root.title)
                color: "#FDBA74"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 22
                font.weight: Font.ExtraBold
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignLeft
                elide: Text.ElideRight
                text: root.title
                textFormat: Text.PlainText
                color: "#F4F4F5"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 18
                font.weight: Font.Bold
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignLeft
                elide: Text.ElideRight
                text: root.subtitle
                textFormat: Text.PlainText
                color: "#A1A1AA"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 13
            }
        }

        Rectangle {
            readonly property bool active: root.status === "active"

            Layout.preferredHeight: 28
            Layout.preferredWidth: statusRow.implicitWidth + 20
            radius: 14
            color: active ? "#1F4ADE80" : "#1FF87171"

            RowLayout {
                id: statusRow
                anchors.centerIn: parent
                spacing: 6

                Rectangle {
                    Layout.preferredWidth: 6
                    Layout.preferredHeight: 6
                    radius: 3
                    color: parent.parent.active ? "#4ADE80" : "#F87171"
                }

                Text {
                    text: parent.parent.active ? qsTr("Active")
                                               : root.status === "dataEnded" ? qsTr("Out of data")
                                               : root.status === "expired" ? qsTr("Time is up") : qsTr("Inactive")
                    color: parent.parent.active ? "#4ADE80" : "#F87171"
                    font.family: AmneziaStyle.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.Bold
                }
            }
        }
    }
}
