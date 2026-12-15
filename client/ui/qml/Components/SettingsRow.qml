import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import QtQuick.Layouts

import Style 1.0

import "../Controls2"

AbstractButton {
    id: root

    property string iconSource
    property string value
    property bool destructive: false
    property bool showArrow: true
    property bool isSwitch: false
    property bool switchedOn: false
    property bool showSeparator: true

    Layout.fillWidth: true
    implicitHeight: 57

    leftPadding: 16
    rightPadding: 16
    opacity: root.down ? 0.6 : 1

    Accessible.name: root.value === "" ? root.text : root.text + " " + root.value

    background: Item {
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            height: 1
            visible: root.showSeparator && root.y > 0
            color: "#23232B"
        }

        FocusRingType {
            radius: 20
            visible: root.visualFocus
        }
    }

    contentItem: RowLayout {
        spacing: 14

        IconImage {
            Layout.preferredWidth: 20
            Layout.preferredHeight: 20
            source: root.iconSource
            sourceSize: Qt.size(20, 20)
            color: root.destructive ? "#F87171" : "#A1A1AA"
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignLeft
            elide: Text.ElideRight
            text: root.text
            color: root.destructive ? "#F87171" : "#F4F4F5"
            font.family: AmneziaStyle.fontFamily
            font.pixelSize: 15
            font.weight: Font.DemiBold
        }

        Text {
            visible: root.value !== ""
            text: root.value
            color: "#A1A1AA"
            font.family: AmneziaStyle.fontFamily
            font.pixelSize: 13
        }

        Rectangle {
            Layout.preferredWidth: 46
            Layout.preferredHeight: 28
            visible: root.isSwitch
            radius: 14
            color: root.switchedOn ? "#FB923C" : "#34343E"

            Behavior on color {
                ColorAnimation { duration: 150 }
            }

            Rectangle {
                readonly property bool atRight: root.switchedOn !== AmneziaStyle.isRightToLeft

                LayoutMirroring.enabled: false
                x: atRight ? parent.width - width - 3 : 3
                y: 3
                width: 22
                height: 22
                radius: 11
                color: "#FFFFFF"

                Behavior on x {
                    NumberAnimation { duration: 150 }
                }
            }
        }

        IconImage {
            Layout.preferredWidth: 18
            Layout.preferredHeight: 18
            visible: root.showArrow && !root.isSwitch
            source: "qrc:/images/controls/chevron-right.svg"
            sourceSize: Qt.size(18, 18)
            rotation: AmneziaStyle.isRightToLeft ? 180 : 0
            color: "#8B8B94"
        }
    }

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }

    Keys.onEnterPressed: root.clicked()
    Keys.onReturnPressed: root.clicked()
}
