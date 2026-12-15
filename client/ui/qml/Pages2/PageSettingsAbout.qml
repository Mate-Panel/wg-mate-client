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

        title: qsTr("About us")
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

            ColumnLayout {
                Layout.fillWidth: true
                Layout.topMargin: 12
                Layout.bottomMargin: 8
                spacing: 2

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 84
                    Layout.preferredHeight: 84
                    Layout.bottomMargin: 10
                    radius: 24
                    color: "#18181D"
                    border.color: "#23232B"

                    Image {
                        anchors.centerIn: parent
                        width: 112
                        height: 112
                        source: "qrc:/images/matelinkMark.svg"
                        sourceSize: Qt.size(112, 112)
                    }
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.application.name
                    color: "#F4F4F5"
                    font.family: AmneziaStyle.fontFamily
                    font.pixelSize: 22
                    font.weight: Font.ExtraBold
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: qsTr("Version %1").arg(SettingsController.getAppVersion().split(" ")[0])
                    color: "#A1A1AA"
                    font.family: AmneziaStyle.fontFamily
                    font.pixelSize: 13

                    TapHandler {
                        onTapped: {
                            GC.copyToClipBoard(SettingsController.getAppVersion())
                            PageController.showNotificationMessage(qsTr("Copied"))
                        }
                    }
                }
            }

            SettingsGroup {
                title: qsTr("App developer")

                RowLayout {
                    Layout.fillWidth: true
                    Layout.margins: 16
                    spacing: 14

                    Rectangle {
                        Layout.alignment: Qt.AlignTop
                        Layout.preferredWidth: 44
                        Layout.preferredHeight: 44
                        radius: 13
                        color: "#24FB923C"

                        IconImage {
                            anchors.centerIn: parent
                            width: 22
                            height: 22
                            source: "qrc:/images/controls/code.svg"
                            sourceSize: Qt.size(22, 22)
                            color: "#FDBA74"
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignLeft
                            text: qsTr("WG-Mate team")
                            color: "#F4F4F5"
                            font.family: AmneziaStyle.fontFamily
                            font.pixelSize: 16
                            font.weight: Font.ExtraBold
                        }

                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignLeft
                            wrapMode: Text.WordWrap
                            text: qsTr("Designer and developer of %1").arg(Qt.application.name)
                            color: "#A1A1AA"
                            font.family: AmneziaStyle.fontFamily
                            font.pixelSize: 13
                        }
                    }
                }

                SettingsRow {
                    iconSource: "qrc:/images/controls/telegram.svg"
                    text: qsTr("App news channel")
                    value: "@WgMate"
                    showArrow: false

                    onClicked: Qt.openUrlExternally("https://t.me/WgMate")
                }

                SettingsRow {
                    iconSource: "qrc:/images/controls/users.svg"
                    text: qsTr("User group")
                    value: "@wgmategroup"
                    showArrow: false

                    onClicked: Qt.openUrlExternally("https://t.me/wgmategroup")
                }

                SettingsRow {
                    iconSource: "qrc:/images/controls/headphones.svg"
                    text: qsTr("App support")
                    value: "@wgmatesupport"
                    showArrow: false

                    onClicked: Qt.openUrlExternally("https://t.me/wgmatesupport")
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: -10
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                horizontalAlignment: Text.AlignLeft
                wrapMode: Text.WordWrap
                text: qsTr("To buy or renew a subscription, message the seller of your subscription.")
                color: "#8B8B94"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 12
            }

            SettingsGroup {
                SettingsRow {
                    iconSource: "qrc:/images/controls/code.svg"
                    text: qsTr("Source code and license")

                    onClicked: licenseSheet.open()
                }
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: qsTr("Based on AmneziaVPN, licensed under GPL-3.0")
                color: "#8B8B94"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 12
            }
        }
    }

    SheetType {
        id: licenseSheet

        parent: root
        defaultColor: "#18181D"
        borderColor: "#2A2A33"
        expandedHeight: licenseColumn.implicitHeight + 44 + PageController.safeAreaBottomMargin

        ColumnLayout {
            id: licenseColumn

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 16
            anchors.leftMargin: 20
            anchors.rightMargin: 20

            spacing: 14

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignLeft
                text: qsTr("Source code and license")
                color: "#F4F4F5"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 20
                font.weight: Font.ExtraBold
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignLeft
                wrapMode: Text.WordWrap
                lineHeight: 1.25
                text: qsTr("%1 is built on the open-source AmneziaVPN client and is distributed under the GNU General Public License version 3. It has been modified by the WG-Mate team since December 2026, and its complete source code is available in our repository.").arg(Qt.application.name)
                color: "#A1A1AA"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 13
            }

            SettingsGroup {
                SettingsRow {
                    iconSource: "qrc:/images/controls/code.svg"
                    text: qsTr("%1 source code").arg(Qt.application.name)

                    onClicked: Qt.openUrlExternally("https://github.com/Mate-Panel/wg-mate-client")
                }

                SettingsRow {
                    iconSource: "qrc:/images/controls/github.svg"
                    text: qsTr("AmneziaVPN source code")

                    onClicked: Qt.openUrlExternally("https://github.com/amnezia-vpn/amnezia-client")
                }

                SettingsRow {
                    iconSource: "qrc:/images/controls/shield-check.svg"
                    text: qsTr("GNU GPL version 3 license")

                    onClicked: Qt.openUrlExternally("https://www.gnu.org/licenses/gpl-3.0.html")
                }
            }
        }
    }
}
