import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
import QtQuick.Layouts

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Components"
import "../Config"

PageType {
    id: root

    readonly property color cardColor: "#16161B"
    readonly property color cardBorder: "#23232B"
    readonly property bool compact: height < 760
    readonly property var servers: {
        const names = { "openvpn": "OpenVPN", "amneziawg": "AmneziaWG", "l2tp": "L2TP" }
        const protocolsByName = new Map()
        PanelLoginController.connections.forEach(connection => {
            const name = connection.name || PanelLoginController.brandName
            protocolsByName.set(name, (protocolsByName.get(name) ?? []).concat(names[connection.protocol] ?? "WireGuard"))
        })
        return Array.from(protocolsByName, ([name, protocols]) => ({ name: name, protocols: protocols.join(" · ") }))
    }

    Connections {
        target: PanelLoginController

        function onErrorOccurred(message) {
            PageController.showErrorMessage(message)
        }

        function onImported(count) {
            PageController.goToPageHome()
            PageController.showNotificationMessage(qsTr("Subscription added"))
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#0E0E11"
    }

    FlickableType {
        id: flickable

        anchors.top: parent.top
        anchors.bottom: footer.top

        contentHeight: content.implicitHeight + 16

        ColumnLayout {
            id: content

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: PageController.safeAreaTopMargin + 8
            anchors.leftMargin: 20
            anchors.rightMargin: 20

            spacing: 12

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 56

                Button {
                    id: backButton

                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 44
                    height: 44

                    background: Rectangle {
                        radius: 14
                        color: backButton.down ? "#22222A" : "#18181D"
                    }

                    contentItem: Item {
                        IconImage {
                            anchors.centerIn: parent
                            width: 20
                            height: 20
                            source: "qrc:/images/controls/arrow-left.svg"
                            sourceSize: Qt.size(20, 20)
                            rotation: AmneziaStyle.isRightToLeft ? 180 : 0
                            color: "#F4F4F5"
                        }
                    }

                    Accessible.name: qsTr("Back")

                    onClicked: {
                        PanelLoginController.reset()
                        PageController.closePage()
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: qsTr("Confirm subscription")
                    color: "#F4F4F5"
                    font.family: AmneziaStyle.fontFamily
                    font.pixelSize: 17
                    font.weight: Font.Bold
                }
            }

            AccountCard {
                Layout.topMargin: 4
                title: PanelLoginController.brandName
                subtitle: qsTr("Account: %1").arg(PanelLoginController.username)
                status: PanelLoginController.status
            }

            UsageCard {
                usedText: PanelLoginController.usedText
                quotaText: PanelLoginController.quotaText
                remainingText: PanelLoginController.remainingText
                usagePercent: PanelLoginController.usagePercent
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 12

                Repeater {
                    model: [
                        {
                            icon: "qrc:/images/controls/history.svg",
                            label: qsTr("Expires"),
                            value: PanelLoginController.daysLeft < 0 ? qsTr("Never") : qsTr("%n day(s) left", "", PanelLoginController.daysLeft),
                            note: PanelLoginController.daysLeft < 0 ? qsTr("No expiry date") : PanelLoginController.expiryText
                        },
                        {
                            icon: "qrc:/images/controls/server.svg",
                            label: qsTr("Servers"),
                            value: qsTr("%n connection(s)", "", PanelLoginController.connections.length),
                            note: qsTr("Synced with the panel")
                        }
                    ]

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: tileColumn.implicitHeight + 32

                        radius: 20
                        color: root.cardColor
                        border.color: root.cardBorder

                        ColumnLayout {
                            id: tileColumn

                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 16
                            spacing: 6

                            IconImage {
                                Layout.preferredWidth: 20
                                Layout.preferredHeight: 20
                                visible: !root.compact
                                source: modelData.icon
                                sourceSize: Qt.size(20, 20)
                                color: "#FB923C"
                            }

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignLeft
                                text: modelData.label
                                color: "#A1A1AA"
                                font.family: AmneziaStyle.fontFamily
                                font.pixelSize: 12
                            }

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignLeft
                                elide: Text.ElideRight
                                text: modelData.value
                                color: "#F4F4F5"
                                font.family: AmneziaStyle.fontFamily
                                font.pixelSize: 16
                                font.weight: Font.Bold
                            }

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignLeft
                                elide: Text.ElideRight
                                text: modelData.note
                                color: "#8B8B94"
                                font.family: AmneziaStyle.fontFamily
                                font.pixelSize: 12
                            }
                        }
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: 8
                horizontalAlignment: Text.AlignLeft
                text: qsTr("Connections to be added")
                color: "#A1A1AA"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: connectionsColumn.implicitHeight

                radius: 20
                color: root.cardColor
                border.color: root.cardBorder

                ColumnLayout {
                    id: connectionsColumn

                    anchors.left: parent.left
                    anchors.right: parent.right
                    spacing: 0

                    Repeater {
                        model: root.servers

                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 58

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 16
                                anchors.rightMargin: 16
                                spacing: 12

                                IconImage {
                                    Layout.preferredWidth: 20
                                    Layout.preferredHeight: 20
                                    source: "qrc:/images/controls/server.svg"
                                    sourceSize: Qt.size(20, 20)
                                    color: "#FB923C"
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    Text {
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignLeft
                                        elide: Text.ElideRight
                                        text: modelData.name
                                        color: "#F4F4F5"
                                        font.family: AmneziaStyle.fontFamily
                                        font.pixelSize: 15
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignLeft
                                        elide: Text.ElideRight
                                        text: modelData.protocols
                                        color: "#8B8B94"
                                        font.family: AmneziaStyle.fontFamily
                                        font.pixelSize: 12
                                    }
                                }
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: 1
                                visible: index < root.servers.length - 1
                                color: root.cardBorder
                            }
                        }
                    }
                }
            }
        }
    }

    ColumnLayout {
        id: footer

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        anchors.bottomMargin: 16 + PageController.safeAreaBottomMargin

        spacing: 10

        Button {
            id: addButton

            Layout.fillWidth: true
            Layout.topMargin: 16
            Layout.preferredHeight: 56

            enabled: PanelLoginController.hasAccount

            background: Rectangle {
                radius: 16
                color: addButton.down ? "#F97316" : "#FB923C"
                opacity: addButton.enabled ? 1 : 0.45
            }

            contentItem: Text {
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: qsTr("Add subscription")
                color: "#1C0D02"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 16
                font.weight: Font.Bold
            }

            onClicked: PanelLoginController.confirm()
        }

        Text {
            Layout.fillWidth: true
            visible: !root.compact
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: qsTr("Servers sync with the panel automatically every 15 minutes")
            color: "#8B8B94"
            font.family: AmneziaStyle.fontFamily
            font.pixelSize: 12
        }
    }
}
