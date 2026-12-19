import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
import QtQuick.Layouts

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Config"
import "../Components"

PageType {
    id: root

    property var groups: []

    readonly property var nodes: groups.reduce((nodes, group) => nodes.concat(group.nodes), [])
    readonly property var currentNode: nodes.find(node => hasServer(node, ServersUiController.defaultServerId)) ?? { servers: [] }
    readonly property bool compact: LocationController.available && nodes.length === 1
    readonly property bool hasBestServer: nodes.length > 1 || (ProtocolController.automatic && currentNode.servers.length > 1)

    function localDigits(text) {
        return AmneziaStyle.isRightToLeft ? text.replace(/\d/g, d => "۰۱۲۳۴۵۶۷۸۹"[d]) : text
    }

    function hasServer(node, serverId) {
        return node.servers.some(server => server.id === serverId)
    }

    function describeNode(serverIds) {
        const order = ["WireGuard", "AmneziaWG", "OpenVPN"]
        const servers = serverIds.map(id => ({ id: id, protocol: ServersUiController.serverProtocolName(id) }))
        servers.sort((left, right) => order.indexOf(left.protocol) - order.indexOf(right.protocol))
        return {
            title: ServersUiController.serverTitle(servers[0].id),
            flag: ServersUiController.serverFlag(servers[0].id),
            servers: servers
        }
    }

    function selectNode(node) {
        const protocol = ServersUiController.serverProtocolName(ServersUiController.defaultServerId)
        SmartConnectController.stop()
        ProtocolController.stop()
        ConnectionController.switchServer((node.servers.find(server => server.protocol === protocol) ?? node.servers[0]).id)
    }

    function loadGroups() {
        const allIds = Array.from({ length: ServersUiController.getServersCount() }, (_, index) => ServersUiController.getServerId(index))
        const groupedIds = []
        const result = PanelLoginController.savedSubscriptions().map(subscription => {
            const idsByNode = new Map()
            subscription.serverIds.forEach((id, index) => {
                if (allIds.includes(id)) {
                    const nodeId = subscription.nodeIds[index]
                    idsByNode.set(nodeId, (idsByNode.get(nodeId) ?? []).concat(id))
                    groupedIds.push(id)
                }
            })
            return { name: subscription.brandName, nodes: Array.from(idsByNode.values(), describeNode) }
        })
        result.push({ name: qsTr("Other servers"), nodes: allIds.filter(id => !groupedIds.includes(id)).map(id => describeNode([id])) })
        const shown = result.filter(group => group.nodes.length > 0)
        if (JSON.stringify(shown) !== JSON.stringify(root.groups)) {
            root.groups = shown
        }
    }

    Component.onCompleted: {
        loadGroups()
        LocationController.refresh()
    }

    Connections {
        target: LocationController

        function onSelected() {
            PageController.showNotificationMessage(ConnectionController.isConnected ? qsTr("Country changed. It takes a few seconds") : qsTr("Country changed"))
        }

        function onErrorOccurred(message) {
            PageController.showErrorMessage(message)
        }
    }

    Connections {
        target: ServersModel

        function onModelReset() {
            root.loadGroups()
        }
    }

    Connections {
        target: PanelLoginController

        function onSavedSubscriptionsChanged() {
            root.loadGroups()
        }

        function onSyncFinished(success) {
            PageController.showNotificationMessage(success ? qsTr("Server list updated") : qsTr("Could not update the server list"))
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#0E0E11"
    }

    Item {
        id: header

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: PageController.safeAreaTopMargin + 8
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        height: 52

        Text {
            anchors.left: parent.left
            anchors.leftMargin: root.wide ? 0 : 58
            anchors.verticalCenter: parent.verticalCenter
            text: qsTr("Servers")
            color: "#F4F4F5"
            font.family: AmneziaStyle.fontFamily
            font.pixelSize: 24
            font.weight: Font.ExtraBold
        }

        Button {
            id: syncButton

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 44
            height: 44

            enabled: !PanelLoginController.syncing

            background: Rectangle {
                radius: 14
                color: syncButton.down ? "#22222A" : "#18181D"
            }

            contentItem: Item {
                IconImage {
                    id: syncIcon

                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    source: "qrc:/images/controls/refresh-cw.svg"
                    sourceSize: Qt.size(20, 20)
                    color: PanelLoginController.syncing ? "#FB923C" : "#F4F4F5"

                    RotationAnimation on rotation {
                        running: PanelLoginController.syncing
                        from: 0
                        to: 360
                        loops: Animation.Infinite
                        duration: 1000
                        onStopped: syncIcon.rotation = 0
                    }
                }
            }

            Accessible.name: qsTr("Sync with the panel")

            onClicked: PanelLoginController.sync()
        }
    }

    FlickableType {
        anchors.top: header.bottom
        anchors.topMargin: 8

        contentHeight: content.implicitHeight + 32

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
                Layout.preferredHeight: serversColumn.implicitHeight + 2
                visible: !root.compact || root.hasBestServer
                radius: 20
                color: "#16161B"
                border.color: "#23232B"

                ColumnLayout {
                    id: serversColumn

                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 1
                    spacing: 0

                    AbstractButton {
                        id: bestServerButton

                        Layout.fillWidth: true
                        implicitHeight: 72
                        leftPadding: 16
                        rightPadding: 16

                        visible: root.hasBestServer
                        opacity: down ? 0.6 : 1
                        Accessible.name: SmartConnectController.running ? qsTr("Cancel") : qsTr("Best server")

                        contentItem: RowLayout {
                            spacing: 14

                            Rectangle {
                                Layout.preferredWidth: 40
                                Layout.preferredHeight: 40
                                radius: 20
                                color: "#FB923C"

                                IconImage {
                                    anchors.centerIn: parent
                                    width: 20
                                    height: 20
                                    source: "qrc:/images/controls/bolt.svg"
                                    sourceSize: Qt.size(20, 20)
                                    color: "#1C0D02"
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignLeft
                                    elide: Text.ElideRight
                                    text: qsTr("Best server")
                                    color: "#F4F4F5"
                                    font.family: AmneziaStyle.fontFamily
                                    font.pixelSize: 15
                                    font.weight: Font.Bold
                                }

                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignLeft
                                    elide: Text.ElideRight
                                    text: !SmartConnectController.running ? qsTr("Connect to the fastest server")
                                          : SmartConnectController.finishing ? qsTr("Connecting to the best server…")
                                          : root.localDigits(qsTr("Testing server %1 of %2").arg(SmartConnectController.step).arg(SmartConnectController.total))
                                    color: SmartConnectController.running ? "#FDBA74" : "#A1A1AA"
                                    font.family: AmneziaStyle.fontFamily
                                    font.pixelSize: 12
                                }
                            }

                            SpinnerType {
                                Layout.preferredWidth: 24
                                Layout.preferredHeight: 24
                                visible: SmartConnectController.running
                            }
                        }

                        onClicked: {
                            if (SmartConnectController.running) {
                                SmartConnectController.cancel()
                                return
                            }
                            ProtocolController.stop()
                            SmartConnectController.start()
                        }
                    }

                    Repeater {
                        model: root.compact ? [] : root.groups

                        ColumnLayout {
                            id: group

                            readonly property var groupData: modelData
                            readonly property bool isFirst: index === 0 && !root.hasBestServer
                            readonly property bool isLast: index === root.groups.length - 1

                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                Layout.fillWidth: true
                                Layout.topMargin: 14
                                Layout.bottomMargin: 2
                                Layout.leftMargin: 16
                                Layout.rightMargin: 16
                                visible: root.groups.length > 1
                                horizontalAlignment: Text.AlignLeft
                                elide: Text.ElideRight
                                text: group.groupData.name
                                color: "#A1A1AA"
                                font.family: AmneziaStyle.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }

                            Repeater {
                                model: group.groupData.nodes

                                Rectangle {
                                    id: card

                                    readonly property var node: modelData
                                    readonly property bool selected: root.hasServer(node, ServersUiController.defaultServerId)
                                    readonly property bool inProgress: selected && (ConnectionController.isConnectionInProgress || SmartConnectController.running
                                                                                    || ProtocolController.waiting)
                                    readonly property bool connected: selected && ConnectionController.isConnected && !inProgress

                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 64

                                    topLeftRadius: group.isFirst && index === 0 && root.groups.length === 1 ? 19 : 0
                                    topRightRadius: topLeftRadius
                                    bottomLeftRadius: group.isLast && index === group.groupData.nodes.length - 1 ? 19 : 0
                                    bottomRightRadius: bottomLeftRadius
                                    color: selected ? "#1E1812" : "transparent"

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.leftMargin: 16
                                        anchors.rightMargin: 16
                                        height: 1
                                        visible: parent.y > 0 || root.hasBestServer
                                        color: "#23232B"
                                    }

                                    AbstractButton {
                                        id: selectButton

                                        anchors.left: parent.left
                                        anchors.right: settingsButton.left
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        anchors.leftMargin: 16

                                        opacity: down ? 0.6 : 1
                                        Accessible.name: card.node.title

                                        contentItem: RowLayout {
                                            spacing: 14

                                            ProtocolBadge {
                                                Layout.preferredWidth: 40
                                                Layout.preferredHeight: 40
                                                visible: card.node.flag === ""
                                                protocol: card.node.servers[0].protocol
                                            }

                                            FlagIcon {
                                                Layout.preferredWidth: 40
                                                Layout.preferredHeight: 40
                                                visible: card.node.flag !== ""
                                                code: card.node.flag
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                horizontalAlignment: Text.AlignLeft
                                                elide: Text.ElideRight
                                                text: card.node.title
                                                color: "#F4F4F5"
                                                font.family: AmneziaStyle.fontFamily
                                                font.pixelSize: 15
                                                font.weight: Font.Bold
                                            }

                                            Rectangle {
                                                Layout.preferredWidth: statusRow.implicitWidth + 20
                                                Layout.preferredHeight: 26
                                                visible: card.connected
                                                radius: 13
                                                color: "#1F4ADE80"

                                                RowLayout {
                                                    id: statusRow

                                                    anchors.centerIn: parent
                                                    spacing: 6

                                                    Rectangle {
                                                        Layout.preferredWidth: 6
                                                        Layout.preferredHeight: 6
                                                        radius: 3
                                                        color: "#4ADE80"
                                                    }

                                                    Text {
                                                        text: qsTr("Connected")
                                                        color: "#4ADE80"
                                                        font.family: AmneziaStyle.fontFamily
                                                        font.pixelSize: 12
                                                        font.weight: Font.Bold
                                                    }
                                                }
                                            }

                                            SpinnerType {
                                                Layout.preferredWidth: 24
                                                Layout.preferredHeight: 24
                                                visible: card.inProgress
                                            }

                                            Rectangle {
                                                Layout.preferredWidth: 24
                                                Layout.preferredHeight: 24
                                                visible: card.selected && !card.connected && !card.inProgress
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

                                        onClicked: {
                                            if (!card.selected) {
                                                root.selectNode(card.node)
                                            }
                                        }
                                    }

                                    AbstractButton {
                                        id: settingsButton

                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        width: 48

                                        opacity: down ? 0.6 : 1
                                        Accessible.name: qsTr("Server settings")

                                        contentItem: Item {
                                            IconImage {
                                                anchors.centerIn: parent
                                                width: 20
                                                height: 20
                                                source: "qrc:/images/controls/more-vertical.svg"
                                                sourceSize: Qt.size(20, 20)
                                                color: "#8B8B94"
                                            }
                                        }

                                        onClicked: {
                                            ServersUiController.setProcessedServerId(card.selected ? ServersUiController.defaultServerId : card.node.servers[0].id)
                                            PageController.goToPage(PageEnum.PageSettingsServerInfo)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            SettingsGroup {
                visible: root.currentNode.servers.length > 1

                SettingsRow {
                    readonly property string protocol: ServersUiController.serverProtocolName(ServersUiController.defaultServerId)

                    iconSource: "qrc:/images/controls/shield-check.svg"
                    text: qsTr("Connection method")
                    value: ProtocolController.waiting ? qsTr("Trying %1…").arg(ServersUiController.serverProtocolName(ProtocolController.nextId))
                           : ProtocolController.automatic ? qsTr("Automatic · %1").arg(protocol) : protocol

                    onClicked: protocolSheet.open()
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: LocationController.available
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignLeft
                        text: qsTr("Country")
                        color: "#A1A1AA"
                        font.family: AmneziaStyle.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }

                    Text {
                        text: qsTr("Changes without disconnecting")
                        color: "#8B8B94"
                        font.family: AmneziaStyle.fontFamily
                        font.pixelSize: 12
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: locationsColumn.implicitHeight + 2
                    radius: 20
                    color: "#16161B"
                    border.color: "#23232B"

                    ColumnLayout {
                        id: locationsColumn

                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 1
                        spacing: 0

                        LocationRow {
                            automatic: true
                            title: qsTr("Automatic")
                            note: qsTr("Recommended choice")
                        }

                        Repeater {
                            id: locationsRepeater

                            model: LocationController.locations

                            LocationRow {
                                locationId: modelData.id
                                title: modelData.title
                                note: modelData.note
                                code: modelData.code
                                ping: modelData.ping
                                reachable: modelData.reachable
                                isLast: index === locationsRepeater.count - 1
                            }
                        }
                    }
                }
            }
        }
    }

    ProtocolSheet {
        id: protocolSheet

        parent: root
        servers: root.currentNode.servers
    }
}
