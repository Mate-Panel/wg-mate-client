import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
import QtQuick.Layouts

import Style 1.0

TabButton {
    id: root

    property bool showBadge: false

    implicitWidth: 56
    implicitHeight: 52
    Layout.fillWidth: true
    Layout.preferredWidth: 1

    hoverEnabled: true

    padding: 0

    icon.width: 22
    icon.height: 22
    icon.color: root.checked ? "#FDBA74" : "#A1A1AA"

    Accessible.name: root.text

    background: Item {
        FocusRingType {
            radius: 12
            visible: root.visualFocus
        }
    }

    contentItem: ColumnLayout {
        spacing: 2

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 56
            Layout.preferredHeight: 30

            radius: 15
            color: root.checked ? "#29FB923C" : root.down ? "#14FFFFFF" : "#00FB923C"

            Behavior on color {
                ColorAnimation { duration: 150 }
            }

            IconImage {
                anchors.centerIn: parent

                width: root.icon.width
                height: root.icon.height

                source: root.icon.source
                sourceSize: Qt.size(root.icon.width, root.icon.height)
                color: root.icon.color

                DotBadgeType {
                    anchors.horizontalCenter: parent.right
                    anchors.verticalCenter: parent.top

                    visible: root.showBadge
                    color: AmneziaStyle.color.accentLight
                }
            }
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: root.text
            color: root.checked ? "#FDBA74" : "#A1A1AA"
            font.family: AmneziaStyle.fontFamily
            font.pixelSize: 12
            font.weight: root.checked ? Font.Bold : Font.Medium
        }
    }

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }

    Keys.onEnterPressed: {
        root.checked = true
        root.clicked()
    }
    Keys.onReturnPressed: {
        root.checked = true
        root.clicked()
    }
}
