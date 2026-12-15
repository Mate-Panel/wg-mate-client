import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
import QtQuick.Layouts

import Style 1.0

import "../Controls2"

AbstractButton {
    id: root

    property string locationId
    property string title
    property string note
    property string code
    property int ping: 0
    property bool reachable: true
    property bool automatic: false
    property bool isLast: false

    readonly property bool chosen: LocationController.pending ? LocationController.pendingId === locationId : LocationController.currentId === locationId
    readonly property bool loading: LocationController.pending && chosen

    Layout.fillWidth: true
    implicitHeight: 64

    leftPadding: 16
    rightPadding: 16
    enabled: root.reachable
    opacity: !root.reachable ? 0.5 : root.down ? 0.6 : 1

    Accessible.name: root.title + " " + root.note

    background: Rectangle {
        topLeftRadius: root.y === 0 ? 19 : 0
        topRightRadius: topLeftRadius
        bottomLeftRadius: root.isLast ? 19 : 0
        bottomRightRadius: bottomLeftRadius
        color: root.chosen ? "#1E1812" : "transparent"

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            height: 1
            visible: root.y > 0
            color: "#23232B"
        }
    }

    contentItem: RowLayout {
        spacing: 14

        FlagIcon {
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40
            code: root.code
            automatic: root.automatic
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignLeft
                elide: Text.ElideRight
                text: root.title
                color: "#F4F4F5"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 15
                font.weight: Font.Bold
            }

            Text {
                Layout.fillWidth: true
                visible: root.note !== ""
                horizontalAlignment: Text.AlignLeft
                elide: Text.ElideRight
                text: root.note
                color: "#A1A1AA"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 12
            }
        }

        Text {
            visible: root.ping > 0 || !root.reachable
            text: root.reachable ? root.ping.toLocaleString(Qt.locale(AmneziaStyle.isRightToLeft ? "fa_IR" : "en_US"), "f", 0) + " ms" : qsTr("Unavailable")
            color: !root.reachable ? "#F87171" : root.ping < 100 ? "#4ADE80" : root.ping < 250 ? "#FDBA74" : "#F87171"
            font.family: AmneziaStyle.fontFamily
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }

        SpinnerType {
            Layout.preferredWidth: 24
            Layout.preferredHeight: 24
            visible: root.loading
        }

        Rectangle {
            Layout.preferredWidth: 24
            Layout.preferredHeight: 24
            visible: root.chosen && !root.loading
            radius: 12
            color: "#FB923C"

            IconImage {
                anchors.centerIn: parent
                width: 16
                height: 16
                source: "qrc:/images/controls/check.svg"
                sourceSize: Qt.size(16, 16)
                color: "#1C0D02"
            }
        }
    }

    onClicked: LocationController.select(root.locationId)
}
