import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
import QtQuick.Layouts

import Style 1.0

Item {
    id: root

    property string title
    property string note
    property bool showLetter: false
    property bool isFirst: false
    property bool isLast: false

    signal removeRequested()

    implicitHeight: 60

    Rectangle {
        anchors.fill: parent
        topLeftRadius: root.isFirst ? 20 : 0
        topRightRadius: root.isFirst ? 20 : 0
        bottomLeftRadius: root.isLast ? 20 : 0
        bottomRightRadius: root.isLast ? 20 : 0
        color: "#16161B"

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            height: 1
            visible: !root.isFirst
            color: "#23232B"
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 4
        spacing: 12

        Rectangle {
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            visible: root.showLetter
            radius: 10
            color: "#24FB923C"

            Text {
                anchors.centerIn: parent
                text: root.title.charAt(0).toUpperCase()
                color: "#FDBA74"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 15
                font.weight: Font.ExtraBold
            }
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
                font.weight: Font.DemiBold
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

        AbstractButton {
            id: removeButton

            Layout.preferredWidth: 44
            Layout.preferredHeight: 44

            opacity: down ? 0.6 : 1
            Accessible.name: qsTr("Remove %1").arg(root.title)

            contentItem: Item {
                IconImage {
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    source: "qrc:/images/controls/close.svg"
                    sourceSize: Qt.size(18, 18)
                    color: "#8B8B94"
                }
            }

            onClicked: root.removeRequested()
        }
    }
}
