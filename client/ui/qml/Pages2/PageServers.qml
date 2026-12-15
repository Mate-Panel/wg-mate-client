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

    property double now: Date.now()
    property var groups: []

    readonly property int serverCount: groups.reduce((count, group) => count + group.servers.length, 0)
    readonly property bool compact: LocationController.available && groups.length === 1 && groups[0].nodeCount === 1 && groups[0].servers.length <= 3

    function localDigits(text) {
        return AmneziaStyle.isRightToLeft ? text.replace(/\d/g, d => "۰۱۲۳۴۵۶۷۸۹"[d]) : text
    }

    function describeServer(serverId) {
        return {
            id: serverId,
            title: ServersUiController.serverTitle(serverId),
            flag: ServersUiController.serverFlag(serverId),
            protocol: ServersUiController.serverProtocolName(serverId)
        }
    }

    function loadGroups() {
        const allIds = Array.from({ length: ServersUiController.getServersCount() }, (_, index) => ServersUiController.getServerId(index))
        const result = PanelLoginController.savedSubscriptions().map(subscription => ({
            name: subscription.brandName,
            syncedAt: subscription.syncedAt,
            nodeCount: subscription.nodeCount,
            servers: subscription.serverIds.filter(id => allIds.includes(id)).map(describeServer)
        }))
        const groupedIds = result.reduce((ids, group) => ids.concat(group.servers.map(server => server.id)), [])
        result.push({ name: "", syncedAt: 0, nodeCount: 0, servers: allIds.filter(id => !groupedIds.includes(id)).map(describeServer) })
        root.groups = result.filter(group => group.servers.length > 0)
    }

    function syncedText(syncedAt) {
        const minutes = Math.max(0, Math.floor((root.now - syncedAt) / 60000))
        if (minutes < 1) {
            return qsTr("synced just now")
        }
        if (minutes < 60) {
            return qsTr("synced %n minute(s) ago", "", minutes)
        }
        if (minutes < 1440) {
            return qsTr("synced %n hour(s) ago", "", Math.floor(minutes / 60))
        }
        return qsTr("synced %n day(s) ago", "", Math.floor(minutes / 1440))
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
            root.now = Date.now()
            root.loadGroups()
        }

        function onSyncFinished(success) {
            PageController.showNotificationMessage(success ? qsTr("Server list updated") : qsTr("Could not update the server list"))
        }
    }

    Timer {
        interval: 30000
        repeat: true
        running: Qt.application.state === Qt.ApplicationActive
        onTriggered: root.now = Date.now()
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
            anchors.leftMargin: 58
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

            spacing: 28

            Button {
                id: bestServerButton

                Layout.fillWidth: true
                Layout.preferredHeight: 56

                visible: root.serverCount > 1

                background: Rectangle {
                    radius: 16
                    color: SmartConnectController.running ? "#18181D" : bestServerButton.down ? "#F97316" : "#FB923C"
                    border.width: SmartConnectController.running ? 1 : 0
                    border.color: "#FB923C"

                    Behavior on color {
                        ColorAnimation { duration: 150 }
                    }
                }

                contentItem: Item {
                    Row {
                        anchors.centerIn: parent
                        spacing: 10

                        IconImage {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 20
                            height: 20
                            visible: !SmartConnectController.running
                            source: "qrc:/images/controls/bolt.svg"
                            sourceSize: Qt.size(20, 20)
                            color: "#1C0D02"
                        }

                        SpinnerType {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: SmartConnectController.running
                            size: SpinnerType.Regular
                            color: "#FB923C"
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: !SmartConnectController.running ? qsTr("Connect to the best server")
                                  : SmartConnectController.finishing ? qsTr("Connecting to the best server…")
                                  : root.localDigits(qsTr("Testing server %1 of %2").arg(SmartConnectController.step).arg(SmartConnectController.total))
                            color: SmartConnectController.running ? "#F4F4F5" : "#1C0D02"
                            font.family: AmneziaStyle.fontFamily
                            font.pixelSize: 15
                            font.weight: Font.Bold
                        }
                    }
                }

                Accessible.name: SmartConnectController.running ? qsTr("Cancel") : qsTr("Connect to the best server")

                onClicked: SmartConnectController.running ? SmartConnectController.cancel() : SmartConnectController.start()
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: root.compact && root.groups[0].servers.length > 1
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    horizontalAlignment: Text.AlignLeft
                    text: qsTr("Connection method")
                    color: "#A1A1AA"
                    font.family: AmneziaStyle.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 54
                    radius: 17
                    color: "#18181D"
                    border.color: "#23232B"

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 5
                        spacing: 4

                        Repeater {
                            model: root.compact ? root.groups[0].servers : []

                            AbstractButton {
                                id: methodButton

                                readonly property bool current: modelData.id === ServersUiController.defaultServerId

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.preferredWidth: 1

                                Accessible.name: modelData.protocol

                                background: Rectangle {
                                    radius: 13
                                    color: methodButton.current ? "#2E2E37" : methodButton.down ? "#22222A" : "transparent"
                                }

                                contentItem: Text {
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                    text: modelData.protocol
                                    color: methodButton.current ? "#F4F4F5" : "#A1A1AA"
                                    font.family: AmneziaStyle.fontFamily
                                    font.pixelSize: 14
                                    font.weight: Font.DemiBold
                                }

                                onClicked: {
                                    if (!methodButton.current) {
                                        SmartConnectController.stop()
                                        ConnectionController.switchServer(modelData.id)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Repeater {
                model: root.compact ? [] : root.groups

                ColumnLayout {
                    id: group

                    readonly property var groupData: modelData

                    Layout.fillWidth: true
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.bottomMargin: 6
                        spacing: 12
                        visible: group.groupData.name !== ""

                        Rectangle {
                            Layout.preferredWidth: 40
                            Layout.preferredHeight: 40
                            radius: 12
                            color: "#24FB923C"

                            Text {
                                anchors.centerIn: parent
                                text: group.groupData.name.charAt(0).toUpperCase()
                                color: "#FDBA74"
                                font.family: AmneziaStyle.fontFamily
                                font.pixelSize: 17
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
                                text: group.groupData.name
                                color: "#F4F4F5"
                                font.family: AmneziaStyle.fontFamily
                                font.pixelSize: 15
                                font.weight: Font.Bold
                            }

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignLeft
                                elide: Text.ElideRight
                                text: root.localDigits(qsTr("%n server(s)", "", group.groupData.servers.length) + qsTr(", ")
                                                       + root.syncedText(group.groupData.syncedAt))
                                color: "#A1A1AA"
                                font.family: AmneziaStyle.fontFamily
                                font.pixelSize: 12
                            }
                        }
                    }

                    Repeater {
                        model: group.groupData.servers

                        Rectangle {
                            id: card

                            readonly property bool selected: modelData.id === ServersUiController.defaultServerId
                            readonly property bool inProgress: selected && (ConnectionController.isConnectionInProgress || SmartConnectController.running)
                            readonly property bool connected: selected && ConnectionController.isConnected && !inProgress

                            Layout.fillWidth: true
                            Layout.preferredHeight: 72

                            radius: 20
                            color: selected ? "#1E1812" : "#16161B"
                            border.width: selected ? 1.5 : 1
                            border.color: selected ? "#FB923C" : "#23232B"

                            AbstractButton {
                                id: selectButton

                                anchors.left: parent.left
                                anchors.right: settingsButton.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: 16

                                opacity: down ? 0.6 : 1
                                Accessible.name: modelData.title + " " + modelData.protocol

                                contentItem: RowLayout {
                                    spacing: 12

                                    ProtocolBadge {
                                        Layout.preferredWidth: 40
                                        Layout.preferredHeight: 40
                                        visible: modelData.flag === ""
                                        protocol: modelData.protocol
                                    }

                                    FlagIcon {
                                        Layout.preferredWidth: 40
                                        Layout.preferredHeight: 40
                                        visible: modelData.flag !== ""
                                        code: modelData.flag
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Text {
                                            Layout.fillWidth: true
                                            horizontalAlignment: Text.AlignLeft
                                            elide: Text.ElideRight
                                            text: modelData.title
                                            color: "#F4F4F5"
                                            font.family: AmneziaStyle.fontFamily
                                            font.pixelSize: 15
                                            font.weight: Font.Bold
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            horizontalAlignment: Text.AlignLeft
                                            elide: Text.ElideRight
                                            text: modelData.protocol
                                            color: "#A1A1AA"
                                            font.family: AmneziaStyle.fontFamily
                                            font.pixelSize: 12
                                        }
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
                                        SmartConnectController.stop()
                                        ConnectionController.switchServer(modelData.id)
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
                                    ServersUiController.setProcessedServerId(modelData.id)
                                    PageController.goToPage(PageEnum.PageSettingsServerInfo)
                                }
                            }
                        }
                    }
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
}
