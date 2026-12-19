import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
import QtQuick.Layouts

import PageEnum 1.0
import Style 1.0

import "../Controls2"

Rectangle {
    id: root

    signal pageRequested(int page)
    signal logoutRequested()

    property string currentPagePath
    property var subscription: ({})

    readonly property int daysLeft: root.subscription.daysLeft ?? -1
    readonly property int usagePercent: root.subscription.usagePercent ?? -1
    readonly property string endedLine: root.subscription.status === "dataEnded" ? qsTr("Out of data")
                                        : root.subscription.status === "expired" ? qsTr("Time is up")
                                        : root.subscription.status === "disabled" ? qsTr("Disabled") : ""
    readonly property bool low: root.usagePercent > 80 || (root.daysLeft >= 0 && root.daysLeft <= 5)

    function localDigits(text) {
        return AmneziaStyle.isRightToLeft ? text.replace(/\d/g, d => "۰۱۲۳۴۵۶۷۸۹"[d]) : text
    }

    function loadSubscription() {
        root.subscription = PanelLoginController.savedSubscription(ServersUiController.defaultServerId)
    }

    component NavRow: AbstractButton {
        id: navRow

        property int page: -1
        property string iconSource
        property string flagCode
        property string badge
        property bool destructive: false
        readonly property bool current: navRow.page >= 0 && root.currentPagePath === PageController.getPagePath(navRow.page)
        readonly property color contentColor: navRow.destructive ? "#F87171" : navRow.current ? "#FDBA74" : "#A1A1AA"

        Layout.fillWidth: true
        implicitHeight: 42
        leftPadding: 14
        rightPadding: 14
        hoverEnabled: true
        Accessible.name: navRow.text

        background: Rectangle {
            radius: 14
            color: navRow.current ? "#29FB923C" : navRow.down ? "#22222A" : navRow.hovered ? "#1B1B21" : "transparent"

            FocusRingType {
                radius: 14
                visible: navRow.visualFocus
            }
        }

        contentItem: RowLayout {
            spacing: 14

            IconImage {
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20
                source: navRow.iconSource
                sourceSize: Qt.size(20, 20)
                color: navRow.contentColor
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignLeft
                elide: Text.ElideRight
                text: navRow.text
                color: navRow.current || navRow.destructive ? navRow.contentColor : "#F4F4F5"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 14
                font.weight: navRow.current ? Font.Bold : Font.Medium
            }

            Text {
                visible: navRow.badge !== ""
                text: navRow.badge
                color: "#FB923C"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 12
                font.weight: Font.Bold
            }

            FlagIcon {
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22
                visible: navRow.flagCode !== ""
                code: navRow.flagCode
            }
        }

        HoverHandler {
            cursorShape: Qt.PointingHandCursor
        }

        Keys.onEnterPressed: navRow.clicked()
        Keys.onReturnPressed: navRow.clicked()

        onClicked: {
            if (navRow.page >= 0) {
                root.pageRequested(navRow.page)
            }
        }
    }

    implicitWidth: 248
    color: "#131318"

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

    Connections {
        target: AmneziaStyle

        function onIsRightToLeftChanged() {
            root.loadSubscription()
        }
    }

    Rectangle {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        width: 1
        color: "#1F1F26"
    }

    Flickable {
        anchors.fill: parent
        contentHeight: Math.max(height, content.implicitHeight + 28)
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        ScrollBar.vertical: ScrollBarType {}

        ColumnLayout {
            id: content

            anchors.fill: parent
            anchors.topMargin: 12
            anchors.bottomMargin: 16
            anchors.leftMargin: 14
            anchors.rightMargin: 14

            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 14
                spacing: 0

                Image {
                    Layout.preferredWidth: 52
                    Layout.preferredHeight: 52
                    source: "qrc:/images/matelinkMark.svg"
                    sourceSize: Qt.size(52, 52)
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignLeft
                    text: Qt.application.name
                    color: "#F4F4F5"
                    font.family: AmneziaStyle.fontFamily
                    font.pixelSize: 18
                    font.weight: Font.ExtraBold
                }
            }

            NavRow {
                page: PageEnum.PageHome
                iconSource: "qrc:/images/controls/home.svg"
                text: qsTr("Home")
            }

            NavRow {
                page: PageEnum.PageServers
                iconSource: "qrc:/images/controls/server.svg"
                text: qsTr("Servers")
                flagCode: ServersUiController.serverFlag(ServersUiController.defaultServerId)
            }

            NavRow {
                page: PageEnum.PageTools
                iconSource: "qrc:/images/controls/grid.svg"
                text: qsTr("Tools")
            }

            NavRow {
                page: PageEnum.PageSettings
                iconSource: "qrc:/images/controls/settings-2.svg"
                text: qsTr("Settings")
            }

            NavRow {
                page: PageEnum.PageSettingsUpdate
                iconSource: "qrc:/images/controls/refresh-cw.svg"
                text: qsTr("App update")
                badge: UpdateNoticeController.version
            }

            NavRow {
                page: PageEnum.PageSettingsAbout
                iconSource: "qrc:/images/controls/info.svg"
                text: qsTr("About us")
            }

            Item {
                Layout.fillHeight: true
                Layout.minimumHeight: 12
            }

            AbstractButton {
                id: planCard

                Layout.fillWidth: true
                Layout.bottomMargin: 8
                visible: root.subscription.usedText !== undefined
                padding: 14
                hoverEnabled: true
                Accessible.name: qsTr("Account")

                background: Rectangle {
                    radius: 18
                    color: planCard.hovered ? "#1E1E25" : "#18181D"
                    border.color: root.endedLine !== "" ? "#80F87171" : root.low ? "#80FB923C" : "#26262E"
                }

                contentItem: ColumnLayout {
                    spacing: 3

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignLeft
                        elide: Text.ElideRight
                        text: root.subscription.brandName ?? ""
                        textFormat: Text.PlainText
                        color: "#F4F4F5"
                        font.family: AmneziaStyle.fontFamily
                        font.pixelSize: 14
                        font.weight: Font.Bold
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignLeft
                        wrapMode: Text.WordWrap
                        text: root.endedLine
                              || (root.subscription.remainingText ? qsTr("%1 left").arg(root.subscription.remainingText) : qsTr("Unlimited data"))
                        color: root.endedLine ? "#FCA5A5" : "#A1A1AA"
                        font.family: AmneziaStyle.fontFamily
                        font.pixelSize: 12
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: root.endedLine === ""
                        horizontalAlignment: Text.AlignLeft
                        text: root.daysLeft < 0 ? qsTr("No expiry date") : root.daysLeft === 0 ? qsTr("Last day")
                              : root.daysLeft === 1 ? root.localDigits(qsTr("1 day left")) : root.localDigits(qsTr("%1 days left").arg(root.daysLeft))
                        color: "#A1A1AA"
                        font.family: AmneziaStyle.fontFamily
                        font.pixelSize: 12
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.topMargin: 5
                        horizontalAlignment: Text.AlignLeft
                        text: qsTr("View account")
                        color: "#FDBA74"
                        font.family: AmneziaStyle.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.Bold
                    }
                }

                HoverHandler {
                    cursorShape: Qt.PointingHandCursor
                }

                onClicked: root.pageRequested(PageEnum.PageSettingsAccount)
            }

            NavRow {
                implicitHeight: 40
                iconSource: "qrc:/images/controls/x-circle.svg"
                text: qsTr("Close application")

                onClicked: PageController.closeApplication()
            }

            NavRow {
                implicitHeight: 40
                destructive: true
                iconSource: "qrc:/images/controls/log-out.svg"
                text: qsTr("Sign out")

                onClicked: root.logoutRequested()
            }

            LanguageSwitch {
                Layout.fillWidth: true
                Layout.topMargin: 6
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: 8
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Version %1").arg(SettingsController.getAppVersion().split(" ")[0])
                color: "#8B8B94"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 12
            }
        }
    }
}
