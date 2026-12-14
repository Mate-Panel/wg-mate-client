import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Controls2/TextTypes"
import "../Config"
import "../Components"

PageType {
    id: root

    Component.onCompleted: linkField.textField.text = PanelLoginController.link

    Connections {
        target: PanelLoginController

        function onErrorOccurred(message) {
            PageController.showNotificationMessage(message)
        }

        function onImported(count) {
            PageController.goToPageHome()
            PageController.showNotificationMessage(qsTr("Subscription added"))
        }
    }

    FlickableType {
        id: flickable

        anchors.top: parent.top

        contentHeight: content.implicitHeight

        ColumnLayout {
            id: content

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right

            spacing: 0

            NavigationBarType {
                Layout.fillWidth: true

                title: qsTr("Sign in with subscription")
                description: qsTr("Paste the subscription link you received from your provider")
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.bottomMargin: 24 + PageController.safeAreaBottomMargin

                spacing: 12

                TextFieldType {
                    id: linkField

                    Layout.fillWidth: true

                    headerText: qsTr("Subscription link")
                    textField.placeholderText: "https://…/sub/…"
                    buttonText: textField.text === "" ? qsTr("Insert") : ""
                    trailingIconSource: textField.text === "" ? "" : "qrc:/images/controls/close.svg"

                    clickedFunc: function() {
                        textField.text = ""
                        textField.paste()
                    }

                    onTrailingClicked: {
                        textField.clear()
                        PanelLoginController.reset()
                        textField.forceActiveFocus()
                    }
                }

                ButtonType {
                    Layout.fillWidth: true

                    visible: !PanelLoginController.hasAccount
                    enabled: linkField.textField.text !== "" && !PanelLoginController.busy
                    loading: PanelLoginController.busy

                    text: qsTr("Continue")

                    onClicked: PanelLoginController.fetch(linkField.textField.text)
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 12

                    visible: PanelLoginController.hasAccount

                    spacing: 0

                    ListItemType {
                        Layout.fillWidth: true

                        text: PanelLoginController.brandName
                        subtitle: qsTr("Provider")
                        icon.source: "qrc:/images/controls/server.svg"
                        interactive: false
                    }

                    ListItemType {
                        Layout.fillWidth: true

                        text: PanelLoginController.username
                        subtitle: qsTr("Account")
                        icon.source: "qrc:/images/controls/tag.svg"
                        interactive: false
                    }

                    ListItemType {
                        Layout.fillWidth: true

                        text: PanelLoginController.usageText
                        subtitle: qsTr("Data usage")
                        icon.source: "qrc:/images/controls/gauge.svg"
                        interactive: false
                    }

                    ListItemType {
                        Layout.fillWidth: true

                        text: PanelLoginController.expiryText
                        subtitle: qsTr("Expires")
                        icon.source: "qrc:/images/controls/history.svg"
                        interactive: false
                    }

                    ListItemType {
                        Layout.fillWidth: true

                        text: qsTr("%n connection(s)", "", PanelLoginController.configCount)
                        subtitle: qsTr("Available servers")
                        icon.source: "qrc:/images/controls/server.svg"
                        interactive: false
                        showSeparator: false
                    }

                    ButtonType {
                        Layout.fillWidth: true
                        Layout.topMargin: 16

                        text: qsTr("Add subscription")

                        onClicked: PanelLoginController.confirm()
                    }
                }
            }
        }
    }
}
