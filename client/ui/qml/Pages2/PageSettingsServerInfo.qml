import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

import Style 1.0

import "./"
import "../Controls2"
import "../Components"

PageType {
    id: root

    readonly property string serverId: ServersUiController.processedServerId
    readonly property string serverTitle: ServersUiController.serverTitle(serverId)
    readonly property string protocolName: ServersUiController.serverProtocolName(serverId)
    readonly property string subscriptionName: PanelLoginController.savedSubscription(serverId).brandName ?? ""

    Rectangle {
        anchors.fill: parent
        color: "#0E0E11"
    }

    PageTopBar {
        id: topBar

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: PageController.safeAreaTopMargin + 8
        anchors.leftMargin: 20
        anchors.rightMargin: 20

        title: qsTr("Server details")
    }

    FlickableType {
        anchors.top: topBar.bottom
        anchors.topMargin: 8

        contentHeight: content.implicitHeight + 36 + PageController.safeAreaBottomMargin

        ColumnLayout {
            id: content

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 12
            anchors.leftMargin: 20
            anchors.rightMargin: 20

            spacing: 20

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 88
                radius: 20
                color: "#16161B"
                border.color: "#23232B"

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 14

                    ProtocolBadge {
                        Layout.preferredWidth: 52
                        Layout.preferredHeight: 52
                        protocol: root.protocolName
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignLeft
                            elide: Text.ElideRight
                            text: root.serverTitle
                            color: "#F4F4F5"
                            font.family: AmneziaStyle.fontFamily
                            font.pixelSize: 18
                            font.weight: Font.ExtraBold
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: root.subscriptionName !== ""
                            horizontalAlignment: Text.AlignLeft
                            elide: Text.ElideRight
                            text: qsTr("From subscription %1").arg(root.subscriptionName)
                            color: "#A1A1AA"
                            font.family: AmneziaStyle.fontFamily
                            font.pixelSize: 13
                        }
                    }
                }
            }

            SettingsGroup {
                SettingsRow {
                    iconSource: "qrc:/images/controls/server.svg"
                    text: qsTr("Protocol")
                    value: root.protocolName
                    showArrow: false
                    interactive: false
                }

                SettingsRow {
                    iconSource: "qrc:/images/controls/globe-2.svg"
                    text: qsTr("Address")
                    value: ServersUiController.serverHostName(root.serverId)
                    showArrow: false
                    interactive: false
                }
            }
        }
    }
}
