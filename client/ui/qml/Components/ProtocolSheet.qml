import QtQuick
import QtQuick.Layouts

import Style 1.0

import "../Controls2"

SheetType {
    id: root

    property var servers: []

    function describe(protocol) {
        return protocol.startsWith("OpenVPN") ? qsTr("Steadiest on restricted networks")
               : protocol.startsWith("AmneziaWG") ? qsTr("When WireGuard is blocked")
               : protocol.startsWith("L2TP") ? qsTr("Older protocol, a last resort")
               : qsTr("Fastest, uses the least battery")
    }

    defaultColor: "#18181D"
    borderColor: "#2A2A33"
    expandedHeight: content.implicitHeight + 40 + PageController.safeAreaBottomMargin

    ColumnLayout {
        id: content

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 16
        anchors.leftMargin: 20
        anchors.rightMargin: 20

        spacing: 16

        Text {
            Layout.fillWidth: true
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            horizontalAlignment: Text.AlignLeft
            text: qsTr("Connection method")
            color: "#F4F4F5"
            font.family: AmneziaStyle.fontFamily
            font.pixelSize: 20
            font.weight: Font.ExtraBold
        }

        SettingsGroup {
            SettingsRow {
                text: qsTr("Automatic (recommended)")
                note: qsTr("If one doesn't connect, the next one is tried")
                isCheck: true
                switchedOn: ProtocolController.automatic

                onClicked: {
                    ProtocolController.automatic = true
                    root.close()
                }
            }

            Repeater {
                model: root.servers

                SettingsRow {
                    text: modelData.protocol
                    note: root.describe(modelData.protocol)
                    isCheck: true
                    switchedOn: !ProtocolController.automatic && modelData.id === ServersUiController.defaultServerId

                    onClicked: {
                        root.close()
                        SmartConnectController.stop()
                        ProtocolController.selectProtocol(modelData.id)
                    }
                }
            }
        }
    }
}
