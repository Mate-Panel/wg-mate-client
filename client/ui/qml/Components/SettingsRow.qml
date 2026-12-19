import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
import QtQuick.Layouts

import Style 1.0

import "../Controls2"

AbstractButton {
    id: root

    property string iconSource
    property string value
    property string note
    property bool destructive: false
    property bool showArrow: true
    property bool isSwitch: false
    property bool isRadio: false
    property bool isCheck: false
    property bool interactive: true
    property bool switchedOn: false
    property bool showSeparator: true

    Layout.fillWidth: true
    implicitHeight: Math.max(root.note === "" ? 54 : 62, contentItem.implicitHeight + 18)

    leftPadding: 16
    rightPadding: 16
    opacity: !root.enabled ? 0.4 : root.down && root.interactive ? 0.6 : 1
    focusPolicy: root.interactive ? Qt.TabFocus : Qt.NoFocus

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

        Rectangle {
            Layout.preferredWidth: 22
            Layout.preferredHeight: 22
            visible: root.isRadio
            radius: 11
            color: "transparent"
            border.width: root.switchedOn ? 7 : 2
            border.color: root.switchedOn ? "#FB923C" : "#4A4A55"
        }

        IconImage {
            Layout.preferredWidth: 20
            Layout.preferredHeight: 20
            visible: root.iconSource !== ""
            source: root.iconSource
            sourceSize: Qt.size(20, 20)
            color: root.destructive ? "#F87171" : root.isCheck && root.switchedOn ? "#FB923C" : "#A1A1AA"
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignLeft
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
                text: root.text
                color: root.destructive ? "#F87171" : "#F4F4F5"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }

            Text {
                Layout.fillWidth: true
                visible: root.note !== ""
                horizontalAlignment: Text.AlignLeft
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
                text: root.note
                color: "#A1A1AA"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 12
            }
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
            visible: root.showArrow && !root.isSwitch && !root.isRadio && !root.isCheck
            source: "qrc:/images/controls/chevron-right.svg"
            sourceSize: Qt.size(18, 18)
            rotation: AmneziaStyle.isRightToLeft ? 180 : 0
            color: "#8B8B94"
        }

        IconImage {
            Layout.preferredWidth: 20
            Layout.preferredHeight: 20
            visible: root.isCheck
            opacity: root.switchedOn ? 1 : 0
            source: "qrc:/images/controls/check.svg"
            sourceSize: Qt.size(20, 20)
            color: "#FB923C"
        }
    }

    HoverHandler {
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    Keys.onEnterPressed: root.clicked()
    Keys.onReturnPressed: root.clicked()
}
