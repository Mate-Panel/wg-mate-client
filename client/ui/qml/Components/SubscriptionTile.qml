import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

import Style 1.0

AbstractButton {
    id: root

    property string value
    property string note
    property int percentLeft: -1
    property bool low: false
    property bool critical: false
    property bool compact: false

    readonly property color warningColor: root.critical ? "#F87171" : "#FB923C"

    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.preferredWidth: 1

    padding: 14
    topPadding: compact ? 8 : 11
    bottomPadding: compact ? 10 : 12
    opacity: down ? 0.6 : 1
    Accessible.name: [root.text, root.value, root.note].join(" ")

    background: Rectangle {
        radius: 20
        color: "#16161B"
        border.color: root.low ? Qt.alpha(root.warningColor, 0.5) : "#23232B"
    }

    contentItem: ColumnLayout {
        spacing: 1

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignLeft
            elide: Text.ElideRight
            text: root.text
            color: "#A1A1AA"
            font.family: AmneziaStyle.fontFamily
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignLeft
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 13
            text: root.value
            color: root.low ? root.warningColor : "#F4F4F5"
            font.family: AmneziaStyle.fontFamily
            font.pixelSize: 19
            font.weight: Font.ExtraBold
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignLeft
            visible: !root.compact
            elide: Text.ElideRight
            text: root.note
            color: "#8B8B94"
            font.family: AmneziaStyle.fontFamily
            font.pixelSize: 12
        }

        Item {
            Layout.fillHeight: true
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 5
            Layout.topMargin: 6
            visible: root.percentLeft >= 0
            radius: 2.5
            color: "#26262E"

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width * Math.max(root.percentLeft, 2) / 100
                radius: 2.5
                color: root.low ? root.warningColor : "#D4D4D8"
            }
        }
    }

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }

    Keys.onEnterPressed: root.clicked()
    Keys.onReturnPressed: root.clicked()
}
