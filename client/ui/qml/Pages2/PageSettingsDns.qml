import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Config"
import "../Components"

PageType {
    id: root

    readonly property var presets: [
        { name: qsTr("Server DNS (default)"), icon: "server", primary: "", secondary: "" },
        { name: qsTr("Maximum security (blocks malware)"), icon: "shield-check", primary: "1.1.1.2", secondary: "1.0.0.2" },
        { name: qsTr("Kids (blocks adult content)"), icon: "users", primary: "1.1.1.3", secondary: "1.0.0.3" },
        { name: qsTr("Developer (bypasses sanctions)"), icon: "code", primary: "178.22.122.100", secondary: "" },
        { name: qsTr("Blocks ads and trackers"), icon: "eye-off", primary: "94.140.14.14", secondary: "94.140.15.15" },
        { name: "Cloudflare", icon: "globe-2", primary: "1.1.1.1", secondary: "1.0.0.1" },
        { name: "Google", icon: "globe-2", primary: "8.8.8.8", secondary: "8.8.4.4" },
        { name: "Quad9", icon: "globe-2", primary: "9.9.9.9", secondary: "149.112.112.112" }
    ]

    property int selectedIndex: {
        const index = root.presets.findIndex(preset => preset.primary === SettingsController.primaryDns
                                                       && preset.secondary === SettingsController.secondaryDns)
        return index < 0 ? root.presets.length : index
    }

    function saveDns(primary, secondary) {
        SettingsController.primaryDns = primary
        SettingsController.secondaryDns = secondary
        PageController.showNotificationMessage(ConnectionController.isConnected ? qsTr("Saved. It takes effect the next time you connect")
                                                                                : qsTr("Settings saved"))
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

        title: qsTr("DNS server")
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

            Text {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                horizontalAlignment: Text.AlignLeft
                wrapMode: Text.WordWrap
                lineHeight: 1.25
                text: qsTr("DNS finds the address of a website. If some sites don't open with the VPN, try another one.")
                color: "#A1A1AA"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 13
            }

            SettingsGroup {
                Repeater {
                    model: root.presets

                    SettingsRow {
                        iconSource: "qrc:/images/controls/" + modelData.icon + ".svg"
                        text: modelData.name
                        note: modelData.primary === "" ? qsTr("Uses the DNS set by the server")
                                                       : [modelData.primary, modelData.secondary].filter(Boolean).join(" · ")
                        isCheck: true
                        switchedOn: root.selectedIndex === index

                        onClicked: {
                            root.selectedIndex = index
                            root.saveDns(modelData.primary, modelData.secondary)
                        }
                    }
                }

                SettingsRow {
                    iconSource: "qrc:/images/controls/settings-2.svg"
                    text: qsTr("Custom")
                    note: qsTr("Enter the address yourself")
                    isCheck: true
                    switchedOn: root.selectedIndex === root.presets.length

                    onClicked: root.selectedIndex = root.presets.length
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: root.selectedIndex === root.presets.length
                spacing: 12

                TextFieldType {
                    id: primaryDns

                    Layout.fillWidth: true

                    headerText: qsTr("Primary DNS")
                    textField.text: SettingsController.primaryDns
                    textField.validator: RegularExpressionValidator {
                        regularExpression: SettingsController.ipAddressRegExp()
                    }
                }

                TextFieldType {
                    id: secondaryDns

                    Layout.fillWidth: true

                    headerText: qsTr("Secondary DNS")
                    textField.text: SettingsController.secondaryDns
                    textField.validator: RegularExpressionValidator {
                        regularExpression: SettingsController.ipAddressRegExp()
                    }
                }

                ButtonType {
                    Layout.fillWidth: true
                    Layout.topMargin: 8

                    text: qsTr("Save")

                    onClicked: {
                        if (!primaryDns.textField.acceptableInput || primaryDns.textField.text === "") {
                            primaryDns.errorText = qsTr("Enter a valid address")
                            return
                        }
                        primaryDns.errorText = ""
                        if (!secondaryDns.textField.acceptableInput && secondaryDns.textField.text !== "") {
                            secondaryDns.errorText = qsTr("Enter a valid address")
                            return
                        }
                        secondaryDns.errorText = ""
                        root.saveDns(primaryDns.textField.text, secondaryDns.textField.text)
                    }
                }
            }
        }
    }
}
