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

    signal serversTabRequested()

    readonly property bool inProgress: ConnectionController.isConnectionInProgress || SmartConnectController.running || ProtocolController.waiting
    readonly property string progressTitle: ProtocolController.waiting ? qsTr("Trying %1…").arg(ServersUiController.serverProtocolName(ProtocolController.nextId))
                                            : !SmartConnectController.running ? ConnectionController.connectionStateText
                                            : SmartConnectController.finishing ? qsTr("Connecting to the best server…") : qsTr("Finding the best server…")
    readonly property string progressNote: SmartConnectController.running && !SmartConnectController.finishing
                                           ? root.localDigits(qsTr("Testing server %1 of %2").arg(SmartConnectController.step).arg(SmartConnectController.total))
                                           : SmartConnectController.running || ProtocolController.waiting || ConnectionController.isCancellable ? qsTr("Tap again to cancel") : qsTr("Please wait a moment")
    readonly property bool connected: ConnectionController.isConnected && !inProgress
    readonly property int latency: LatencyController.latency
    readonly property string protocolName: ServersUiController.defaultServerDefaultContainerName
    readonly property string serverName: ServersUiController.serverTitle(ServersUiController.defaultServerId)
    readonly property string serverFlag: ServersUiController.serverFlag(ServersUiController.defaultServerId)
    readonly property bool rightToLeft: AmneziaStyle.isRightToLeft
    readonly property var location: LocationController.current
    readonly property string locationNote: {
        const parts = [root.protocolName]
        if (LocationController.currentId === "") {
            parts.unshift(qsTr("Automatic"))
        }
        return parts.join(" · ")
    }

    property double now: Date.now()
    property var subscription: ({})
    readonly property bool subscriptionEnded: ["dataEnded", "expired", "disabled"].includes(root.subscription.status)

    readonly property bool landscape: GC.isMobile() && width > height && width >= 480
    readonly property bool shortLandscape: landscape && height < 480
    readonly property bool split: wide || landscape
    readonly property real fit: wide ? 1 : Math.max(0, Math.min(1, (height - PageController.safeAreaTopMargin - 492) / 124))

    function sized(small, large) {
        return Math.round(small + (large - small) * root.fit)
    }

    function localDigits(text) {
        return root.rightToLeft ? text.replace(/\d/g, d => "۰۱۲۳۴۵۶۷۸۹"[d]) : text
    }

    function clockText() {
        const seconds = Math.max(0, Math.floor((root.now - ConnectionController.connectedAt) / 1000))
        const parts = [Math.floor(seconds / 3600), Math.floor(seconds / 60) % 60, seconds % 60]
        return localDigits(parts.map(part => String(part).padStart(2, "0")).join(":"))
    }

    function speedNumber(mbps) {
        const kilo = mbps < 1
        const value = kilo ? Math.round(mbps * 100) * 10 : mbps
        return Number(value).toLocaleString(Qt.locale(root.rightToLeft ? "fa_IR" : "en_US"), "f", kilo || value >= 100 ? 0 : 1)
    }

    function loadSubscription() {
        root.subscription = PanelLoginController.savedSubscription(ServersUiController.defaultServerId)
    }

    onRightToLeftChanged: loadSubscription()
    Component.onCompleted: loadSubscription()

    Connections {
        target: PanelLoginController

        function onSavedSubscriptionsChanged() {
            root.loadSubscription()
        }
    }

    Connections {
        target: ServersUiController

        function onDefaultServerIdChanged() {
            root.loadSubscription()
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.connected && Qt.application.state === Qt.ApplicationActive
        triggeredOnStart: true
        onTriggered: root.now = Date.now()
    }

    Rectangle {
        anchors.fill: parent
        color: "#0E0E11"
    }

    FlickableType {
        id: flickable

        anchors.top: parent.top

        contentHeight: Math.max(flickable.height, column.implicitHeight + column.anchors.topMargin + column.anchors.bottomMargin)

        ColumnLayout {
            id: column

            anchors.fill: parent
            anchors.topMargin: PageController.safeAreaTopMargin + 8
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            anchors.bottomMargin: root.sized(8, 16)

            spacing: 0

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 52
                visible: !root.shortLandscape

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.wide
                    text: qsTr("Connection")
                    color: "#F4F4F5"
                    font.family: AmneziaStyle.fontFamily
                    font.pixelSize: 24
                    font.weight: Font.ExtraBold
                }

                Row {
                    anchors.centerIn: parent
                    visible: !root.wide
                    spacing: -5
                    LayoutMirroring.enabled: false

                    Image {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 52
                        height: 52
                        source: "qrc:/images/matelinkMark.svg"
                        sourceSize: Qt.size(52, 52)
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Matelink"
                        color: "#F4F4F5"
                        font.family: AmneziaStyle.fontFamily
                        font.pixelSize: 17
                        font.weight: Font.ExtraBold
                    }
                }

                Button {
                    id: loggingButton

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 44
                    height: 44

                    visible: SettingsController.isLoggingEnabled

                    background: Rectangle {
                        radius: 14
                        color: loggingButton.down ? "#22222A" : "#18181D"
                    }

                    contentItem: Item {
                        IconImage {
                            anchors.centerIn: parent
                            width: 20
                            height: 20
                            source: "qrc:/images/controls/bug.svg"
                            sourceSize: Qt.size(20, 20)
                            color: "#FDBA74"
                        }
                    }

                    Accessible.name: qsTr("Logging enabled")

                    onClicked: PageController.goToPage(PageEnum.PageSettingsLogging)
                }
            }

            GridLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.topMargin: root.wide ? 12 : 0

                columns: root.split ? 2 : 1
                columnSpacing: 20
                rowSpacing: 0

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 11

                    implicitHeight: hero.implicitHeight

                    Rectangle {
                        anchors.fill: parent
                        visible: root.wide
                        radius: 24
                        color: "#131318"
                        border.color: "#23232B"
                    }

                    ColumnLayout {
                        id: hero

                        anchors.fill: parent
                        spacing: 0

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: root.wide ? 28 : root.sized(0, 12)
                            spacing: 10

                            Rectangle {
                                Layout.preferredWidth: 19
                                Layout.preferredHeight: 19
                                visible: root.connected
                                radius: 9.5
                                color: "#294ADE80"

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 9
                                    height: 9
                                    radius: 4.5
                                    color: "#4ADE80"
                                }
                            }

                            Text {
                                text: root.connected ? qsTr("You are connected")
                                                     : root.inProgress ? root.progressTitle : qsTr("You are not connected")
                                color: "#F4F4F5"
                                font.family: AmneziaStyle.fontFamily
                                font.pixelSize: root.sized(19, 22)
                                font.weight: Font.ExtraBold
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: root.sized(0, 4)
                            Layout.preferredHeight: 26
                            verticalAlignment: Text.AlignVCenter

                            text: root.connected ? root.clockText()
                                                 : !root.inProgress ? qsTr("Tap the button to connect")
                                                                    : root.progressNote
                            color: root.connected ? "#FDBA74" : "#A1A1AA"
                            font.family: AmneziaStyle.fontFamily
                            font.pixelSize: root.connected ? 16 : 14
                            font.weight: root.connected ? Font.DemiBold : Font.Normal
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: root.sized(112, 120)
                            Layout.topMargin: root.sized(4, 12)
                            Layout.bottomMargin: root.sized(4, 12)

                            ConnectButton {
                                anchors.centerIn: parent
                                width: Math.min(root.wide ? 230 : implicitWidth, parent.width / 1.4, parent.height / (1.2 + 0.2 * root.fit))
                                height: width
                            }
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: root.wide
                    Layout.preferredWidth: 10

                    columns: 1
                    rowSpacing: 0

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.row: root.wide ? 1 : 0
                        Layout.topMargin: root.wide ? 12 : 0
                        visible: !root.shortLandscape || !root.subscriptionEnded
                        spacing: root.wide ? 12 : 0

                        Repeater {
                            model: [
                                { icon: "qrc:/images/controls/traffic-down.svg", label: qsTr("Download") },
                                { icon: "qrc:/images/controls/traffic-up.svg", label: qsTr("Upload") }
                            ]

                            Item {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                Layout.preferredHeight: root.wide ? 88 : root.sized(42, 48)

                                Rectangle {
                                    anchors.fill: parent
                                    visible: root.wide
                                    radius: 20
                                    color: "#16161B"
                                    border.color: "#23232B"
                                }

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 1
                                    height: 32
                                    visible: index === 1 && !root.wide
                                    color: "#26262E"
                                }

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 10

                                    IconImage {
                                        Layout.preferredWidth: 20
                                        Layout.preferredHeight: 20
                                        source: modelData.icon
                                        sourceSize: Qt.size(20, 20)
                                        color: root.connected ? "#FB923C" : "#6B6B75"
                                    }

                                    ColumnLayout {
                                        Layout.preferredWidth: 84
                                        spacing: 0

                                        Text {
                                            Layout.fillWidth: true
                                            horizontalAlignment: Text.AlignLeft
                                            text: modelData.label
                                            color: "#A1A1AA"
                                            font.family: AmneziaStyle.fontFamily
                                            font.pixelSize: 12
                                        }

                                        RowLayout {
                                            id: speedRow

                                            property real mbps: index === 0 ? ConnectionController.downloadMbps : ConnectionController.uploadMbps

                                            Behavior on mbps {
                                                NumberAnimation { duration: 500; easing.type: Easing.InOutSine }
                                            }

                                            Layout.fillWidth: true
                                            spacing: 4

                                            Text {
                                                text: root.connected ? root.speedNumber(speedRow.mbps) : "—"
                                                color: "#F4F4F5"
                                                font.family: AmneziaStyle.fontFamily
                                                font.pixelSize: 15
                                                font.weight: Font.Bold
                                                font.features: { "tnum": 1 }
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                visible: root.connected
                                                horizontalAlignment: Text.AlignLeft
                                                text: speedRow.mbps < 1 ? "Kbps" : "Mbps"
                                                color: "#A1A1AA"
                                                font.family: AmneziaStyle.fontFamily
                                                font.pixelSize: 12
                                            }

                                            Item {
                                                Layout.fillWidth: true
                                                visible: !root.connected
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.row: root.wide ? 0 : 1
                        Layout.topMargin: root.wide ? 0 : root.sized(8, 16)
                        Layout.preferredHeight: serverRow.height + pingRow.height + 1

                        radius: 20
                        color: "#16161B"
                        border.color: "#23232B"

                        AbstractButton {
                            id: serverRow

                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: root.sized(58, 66)

                            leftPadding: 16
                            rightPadding: 16
                            opacity: down ? 0.6 : 1
                            Accessible.name: changeLabel.text

                            contentItem: RowLayout {
                                spacing: 12

                                ProtocolBadge {
                                    Layout.preferredWidth: 40
                                    Layout.preferredHeight: 40
                                    visible: !LocationController.available && root.serverFlag === ""
                                    protocol: root.protocolName
                                }

                                FlagIcon {
                                    Layout.preferredWidth: 40
                                    Layout.preferredHeight: 40
                                    visible: LocationController.available || root.serverFlag !== ""
                                    code: LocationController.available ? root.location.code : root.serverFlag
                                    automatic: LocationController.available && LocationController.currentId === "" && root.location.code === ""
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    Text {
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignLeft
                                        elide: Text.ElideRight
                                        text: LocationController.available ? (root.location.title || qsTr("Automatic")) : root.serverName
                                        color: "#F4F4F5"
                                        font.family: AmneziaStyle.fontFamily
                                        font.pixelSize: 15
                                        font.weight: Font.Bold
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignLeft
                                        elide: Text.ElideRight
                                        text: LocationController.available ? root.locationNote : root.protocolName
                                        color: "#A1A1AA"
                                        font.family: AmneziaStyle.fontFamily
                                        font.pixelSize: 12
                                    }
                                }

                                Text {
                                    id: changeLabel

                                    visible: !root.shortLandscape
                                    text: LocationController.available ? qsTr("Change country") : qsTr("Change server")
                                    color: "#FDBA74"
                                    font.family: AmneziaStyle.fontFamily
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                }

                                IconImage {
                                    Layout.preferredWidth: 18
                                    Layout.preferredHeight: 18
                                    source: "qrc:/images/controls/chevron-right.svg"
                                    sourceSize: Qt.size(18, 18)
                                    rotation: root.rightToLeft ? 180 : 0
                                    color: "#8B8B94"
                                }
                            }

                            onClicked: root.serversTabRequested()
                        }

                        Rectangle {
                            anchors.top: serverRow.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 16
                            anchors.rightMargin: 16
                            height: 1
                            color: "#23232B"
                        }

                        AbstractButton {
                            id: pingRow

                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            height: root.sized(45, 50)

                            leftPadding: 16
                            rightPadding: 16
                            opacity: down ? 0.6 : 1
                            Accessible.name: qsTr("Ping")

                            contentItem: RowLayout {
                                spacing: 12

                                Item {
                                    Layout.preferredWidth: 40
                                    Layout.preferredHeight: 20

                                    IconImage {
                                        anchors.centerIn: parent
                                        width: 20
                                        height: 20
                                        source: "qrc:/images/controls/gauge.svg"
                                        sourceSize: Qt.size(20, 20)
                                        color: root.connected ? "#FB923C" : "#A1A1AA"
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignLeft
                                    elide: Text.ElideRight
                                    text: qsTr("Ping")
                                    color: "#F4F4F5"
                                    font.family: AmneziaStyle.fontFamily
                                    font.pixelSize: 14
                                    font.weight: Font.Medium
                                }

                                Text {
                                    text: LatencyController.measuring ? qsTr("Measuring…") : root.latency > 0 ? root.localDigits(String(root.latency)) + " ms"
                                          : root.latency < 0 ? qsTr("No response") : root.connected && LatencyController.available ? qsTr("Tap to check") : "—"
                                    color: LatencyController.measuring || root.latency === 0 ? "#A1A1AA" : root.latency > 0 && root.latency < 150 ? "#4ADE80"
                                           : root.latency > 0 && root.latency < 300 ? "#FDBA74" : "#F87171"
                                    font.family: AmneziaStyle.fontFamily
                                    font.pixelSize: 14
                                    font.weight: Font.Bold
                                    font.features: { "tnum": 1 }
                                }
                            }

                            onClicked: LatencyController.measure()
                        }
                    }

                    RowLayout {
                        id: subscriptionTiles

                        readonly property int usagePercent: root.subscription.usagePercent ?? -1
                        readonly property int daysLeft: root.subscription.daysLeft ?? -1

                        Layout.fillWidth: true
                        Layout.fillHeight: false
                        Layout.topMargin: root.sized(8, 12)

                        Layout.row: 2

                        visible: !root.wide && !root.shortLandscape && root.subscription.usedText !== undefined && !root.subscriptionEnded
                        spacing: 10

                        SubscriptionTile {
                            compact: root.fit < 0.5
                            text: qsTr("Data left")
                            value: root.subscription.remainingText || qsTr("Unlimited")
                            note: root.subscription.quotaText ? qsTr("of %1").arg(root.subscription.quotaText) : qsTr("%1 used").arg(root.subscription.usedText)
                            percentLeft: subscriptionTiles.usagePercent < 0 ? -1 : 100 - subscriptionTiles.usagePercent
                            low: subscriptionTiles.usagePercent > 80
                            critical: subscriptionTiles.usagePercent > 95

                            onClicked: PageController.goToPage(PageEnum.PageSettingsAccount)
                        }

                        SubscriptionTile {
                            compact: root.fit < 0.5
                            text: qsTr("Time left")
                            value: subscriptionTiles.daysLeft < 0 ? qsTr("Unlimited") : subscriptionTiles.daysLeft === 0 ? qsTr("Last day")
                                   : subscriptionTiles.daysLeft === 1 ? root.localDigits(qsTr("1 day")) : root.localDigits(qsTr("%1 days").arg(subscriptionTiles.daysLeft))
                            note: root.subscription.expiryText ? qsTr("until %1").arg(root.subscription.expiryText)
                                  : root.subscription.holdDays > 0 ? qsTr("From the first connection") : qsTr("No expiry date")
                            low: subscriptionTiles.daysLeft >= 0 && subscriptionTiles.daysLeft <= 5
                            critical: subscriptionTiles.daysLeft <= 1

                            onClicked: PageController.goToPage(PageEnum.PageSettingsAccount)
                        }
                    }

                    AbstractButton {
                        id: endedCard

                        Layout.fillWidth: true
                        Layout.row: 3
                        Layout.topMargin: root.sized(8, 12)

                        visible: root.subscriptionEnded
                        padding: root.sized(12, 16)
                        opacity: down ? 0.6 : 1
                        Accessible.name: endedTitle.text

                        background: Rectangle {
                            radius: 20
                            color: "#1FF87171"
                            border.color: "#80F87171"
                        }

                        contentItem: RowLayout {
                            spacing: 14

                            IconImage {
                                Layout.preferredWidth: 24
                                Layout.preferredHeight: 24
                                source: "qrc:/images/controls/x-circle.svg"
                                sourceSize: Qt.size(24, 24)
                                color: "#F87171"
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    id: endedTitle

                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignLeft
                                    wrapMode: Text.WordWrap
                                    text: root.subscription.status === "dataEnded" ? qsTr("Your subscription is out of data")
                                          : root.subscription.status === "expired" ? qsTr("Your subscription time is up") : qsTr("Your subscription is disabled")
                                    color: "#F4F4F5"
                                    font.family: AmneziaStyle.fontFamily
                                    font.pixelSize: 15
                                    font.weight: Font.Bold
                                }

                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignLeft
                                    wrapMode: Text.WordWrap
                                    text: root.subscription.status === "disabled" ? qsTr("Message your seller to find out why") : qsTr("Message your seller to renew it")
                                    color: "#FCA5A5"
                                    font.family: AmneziaStyle.fontFamily
                                    font.pixelSize: 12
                                }
                            }
                        }

                        onClicked: PageController.goToPage(PageEnum.PageSettingsAccount)
                    }

                    SettingsGroup {
                        Layout.row: 4
                        Layout.topMargin: 20

                        visible: root.wide
                        title: qsTr("Connection details")

                        SettingsRow {
                            iconSource: "qrc:/images/controls/shield-check.svg"
                            text: qsTr("Connection method")
                            value: root.protocolName

                            onClicked: root.serversTabRequested()
                        }

                        SettingsRow {
                            iconSource: "qrc:/images/controls/server.svg"
                            text: qsTr("DNS server")
                            value: SettingsController.primaryDns === "" ? qsTr("Default") : SettingsController.primaryDns

                            onClicked: PageController.goToPage(PageEnum.PageSettingsDns)
                        }
                    }

                    Item {
                        Layout.row: 5
                        Layout.fillHeight: true
                        visible: root.wide
                    }
                }
            }
        }
    }
}
