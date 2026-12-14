import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Config"
import "../Controls2/TextTypes"
import "../Components"

PageType {
    id: root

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
            }

            Image {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 112
                Layout.preferredHeight: 112

                source: "qrc:/images/matelinkMark.svg"
                sourceSize: Qt.size(112 * Screen.devicePixelRatio, 112 * Screen.devicePixelRatio)
                fillMode: Image.PreserveAspectFit
            }

            H1TextType {
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                horizontalAlignment: Text.AlignHCenter
                text: Qt.application.name
            }

            BodyTextType {
                Layout.fillWidth: true
                Layout.topMargin: 8
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                horizontalAlignment: Text.AlignHCenter
                color: AmneziaStyle.color.textSecondary
                text: qsTr("VPN client for WireGuard, AmneziaWG and OpenVPN")
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.topMargin: 32
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.bottomMargin: 24 + PageController.safeAreaBottomMargin

                spacing: 24

                ColumnLayout {
                    Layout.fillWidth: true

                    spacing: 12

                    BodyTextType {
                        Layout.fillWidth: true

                        color: AmneziaStyle.color.textTertiary
                        text: qsTr("Contact us")
                    }

                    ColumnLayout {
                        Layout.fillWidth: true

                        spacing: 0

                        ListItemType {
                            Layout.fillWidth: true

                            text: qsTr("Telegram channel")
                            subtitle: "@WgMate"
                            icon.source: "qrc:/images/controls/telegram.svg"

                            onClicked: Qt.openUrlExternally("https://t.me/WgMate")
                        }

                        ListItemType {
                            Layout.fillWidth: true

                            text: qsTr("Telegram group")
                            subtitle: "@wgmategroup"
                            icon.source: "qrc:/images/controls/telegram.svg"

                            onClicked: Qt.openUrlExternally("https://t.me/wgmategroup")
                        }

                        ListItemType {
                            Layout.fillWidth: true

                            text: qsTr("Support")
                            subtitle: "@wgmatesupport"
                            icon.source: "qrc:/images/controls/headphones.svg"

                            onClicked: Qt.openUrlExternally("https://t.me/wgmatesupport")
                        }

                        ListItemType {
                            Layout.fillWidth: true

                            text: qsTr("Source code")
                            subtitle: "github.com/Mate-Panel/wg-mate-client"
                            icon.source: "qrc:/images/controls/github.svg"

                            onClicked: Qt.openUrlExternally("https://github.com/Mate-Panel/wg-mate-client")
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true

                    spacing: 12

                    BodyTextType {
                        Layout.fillWidth: true

                        color: AmneziaStyle.color.textTertiary
                        text: qsTr("Based on AmneziaVPN")
                    }

                    BodyTextType {
                        Layout.fillWidth: true

                        color: AmneziaStyle.color.textSecondary
                        text: qsTr("%1 is built on the open-source AmneziaVPN client and is distributed under the GNU General Public License version 3. It has been modified by the %1 team since December 2026, and its complete source code is available in our repository.").arg(Qt.application.name)
                    }

                    ColumnLayout {
                        Layout.fillWidth: true

                        spacing: 0

                        ListItemType {
                            Layout.fillWidth: true

                            text: qsTr("AmneziaVPN source code")
                            subtitle: "github.com/amnezia-vpn/amnezia-client"
                            icon.source: "qrc:/images/controls/github.svg"

                            onClicked: Qt.openUrlExternally("https://github.com/amnezia-vpn/amnezia-client")
                        }

                        ListItemType {
                            Layout.fillWidth: true

                            text: qsTr("GNU GPL version 3 license")
                            subtitle: "gnu.org/licenses/gpl-3.0"
                            icon.source: "qrc:/images/controls/file-check-2.svg"

                            onClicked: Qt.openUrlExternally("https://www.gnu.org/licenses/gpl-3.0.html")
                        }
                    }
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter

                    spacing: 4

                    CaptionTextType {
                        text: SettingsController.getAppVersion()
                    }

                    IconButtonType {
                        size: IconButtonType.Small
                        icon.source: "qrc:/images/controls/copy.svg"
                        Accessible.name: qsTr("Copy version")

                        onClicked: {
                            GC.copyToClipBoard(SettingsController.getAppVersion())
                            PageController.showNotificationMessage(qsTr("Copied"))
                        }
                    }
                }
            }
        }
    }
}
