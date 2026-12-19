import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
import QtQuick.Layouts

import Style 1.0

import "../Controls2"

SheetType {
    id: root

    defaultColor: "#18181D"
    borderColor: "#2A2A33"
    expandedHeight: content.implicitHeight + 48 + PageController.safeAreaBottomMargin

    ColumnLayout {
        id: content

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 20
        anchors.leftMargin: 20
        anchors.rightMargin: 20

        spacing: 0

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 60
            Layout.preferredHeight: 60
            radius: 20
            color: "#1FF87171"

            IconImage {
                anchors.centerIn: parent
                width: 28
                height: 28
                source: "qrc:/images/controls/log-out.svg"
                sourceSize: Qt.size(28, 28)
                color: "#F87171"
            }
        }

        Text {
            Layout.fillWidth: true
            Layout.topMargin: 16
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: qsTr("Sign out of your account?")
            color: "#F4F4F5"
            font.family: AmneziaStyle.fontFamily
            font.pixelSize: 20
            font.weight: Font.ExtraBold
        }

        Text {
            Layout.fillWidth: true
            Layout.topMargin: 8
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: qsTr("The VPN disconnects, and your subscription and all servers are removed from this device. You need your subscription link to sign in again.")
            color: "#A1A1AA"
            lineHeight: 1.25
            font.family: AmneziaStyle.fontFamily
            font.pixelSize: 14
        }

        Button {
            id: confirmButton

            Layout.fillWidth: true
            Layout.topMargin: 24
            Layout.preferredHeight: 54

            background: Rectangle {
                radius: 16
                color: confirmButton.down ? "#B91C1C" : "#DC2626"
            }

            contentItem: Text {
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: qsTr("Sign out and remove servers")
                color: "#FFFFFF"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 16
                font.weight: Font.Bold
            }

            onClicked: {
                root.close()
                SmartConnectController.stop()
                ProtocolController.stop()
                if (ConnectionController.isConnected || ConnectionController.isConnectionInProgress) {
                    ConnectionController.closeConnection()
                }
                PanelLoginController.logout()
                PageController.goToPageHome()
            }
        }

        Button {
            id: cancelButton

            Layout.fillWidth: true
            Layout.topMargin: 10
            Layout.preferredHeight: 54

            background: Rectangle {
                radius: 16
                color: cancelButton.down ? "#34343E" : "#26262E"
            }

            contentItem: Text {
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: qsTr("Cancel")
                color: "#F4F4F5"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 16
                font.weight: Font.Bold
            }

            onClicked: root.close()
        }
    }
}
