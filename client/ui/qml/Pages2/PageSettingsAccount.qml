import QtQuick
import QtQuick.Layouts

import Style 1.0

import "./"
import "../Controls2"
import "../Components"

PageType {
    id: root

    property var account: ({})

    function localDigits(text) {
        return AmneziaStyle.isRightToLeft ? text.replace(/\d/g, d => "۰۱۲۳۴۵۶۷۸۹"[d]) : text
    }

    function loadAccount() {
        const subscriptions = PanelLoginController.savedSubscriptions()
        root.account = subscriptions.length > 0 ? subscriptions[0] : ({})
    }

    Component.onCompleted: root.loadAccount()

    Connections {
        target: PanelLoginController

        function onSavedSubscriptionsChanged() {
            root.loadAccount()
        }

        function onSyncFinished(success) {
            PageController.showNotificationMessage(success ? qsTr("Account information updated") : qsTr("Could not update the account information"))
        }
    }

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

        title: qsTr("Account")

        TopBarButton {
            enabled: !PanelLoginController.syncing
            iconSource: "qrc:/images/controls/refresh-cw.svg"
            Accessible.name: qsTr("Sync with the panel")

            onClicked: PanelLoginController.sync()
        }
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

            spacing: 12

            AccountCard {
                title: root.account.username ?? ""
                subtitle: root.account.brandName ?? ""
                status: root.account.status ?? ""
            }

            UsageCard {
                usedText: root.account.usedText ?? ""
                quotaText: root.account.quotaText ?? ""
                remainingText: root.account.remainingText ?? ""
                usagePercent: root.account.usagePercent ?? -1
            }

            SettingsGroup {
                SettingsRow {
                    iconSource: "qrc:/images/controls/history.svg"
                    text: qsTr("Expires")
                    note: root.account.daysLeft >= 0 ? root.localDigits(qsTr("%n day(s) left", "", root.account.daysLeft)) : ""
                    value: root.account.expiryText ?? ""
                    showArrow: false
                    interactive: false
                }

                SettingsRow {
                    iconSource: "qrc:/images/controls/server.svg"
                    text: qsTr("Servers")
                    value: root.account.serversText ?? ""
                    showArrow: false
                    interactive: false
                }

                SettingsRow {
                    iconSource: "qrc:/images/controls/refresh-cw.svg"
                    text: qsTr("Last update")
                    value: root.account.syncedText ?? ""
                    showArrow: false
                    interactive: false
                }
            }
        }
    }
}
