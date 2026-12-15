import QtQuick
import QtQuick.Controls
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

        title: qsTr("About")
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
                spacing: 4

                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 84
                    Layout.preferredHeight: 84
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
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 8
                    text: Qt.application.name
                    color: "#F4F4F5"
                    font.family: AmneziaStyle.fontFamily
                    font.pixelSize: 22
                    font.weight: Font.ExtraBold
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: qsTr("VPN client for WireGuard, AmneziaWG and OpenVPN")
                    color: "#A1A1AA"
                    font.family: AmneziaStyle.fontFamily
                    font.pixelSize: 13
                }

                Button {
                    id: versionButton

                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 8
                    Layout.preferredHeight: 44

                    leftPadding: 18
                    rightPadding: 18

                    background: Rectangle {
                        radius: 22
                        color: versionButton.down ? "#22222A" : "#16161B"
                        border.color: "#23232B"
                    }

                    contentItem: Text {
                        verticalAlignment: Text.AlignVCenter
                        text: qsTr("Version %1").arg(SettingsController.getAppVersion().split(" ")[0])
                        color: "#A1A1AA"
                        font.family: AmneziaStyle.fontFamily
                        font.pixelSize: 13
                    }

                    onClicked: {
                        GC.copyToClipBoard(SettingsController.getAppVersion())
                        PageController.showNotificationMessage(qsTr("Copied"))
                    }
                }
            }

            SettingsGroup {
                title: qsTr("Contact us")

                SettingsRow {
                    iconSource: "qrc:/images/controls/telegram.svg"
                    text: qsTr("Telegram channel")
                    value: "@WgMate"
                    showArrow: false

                    onClicked: Qt.openUrlExternally("https://t.me/WgMate")
                }

                SettingsRow {
                    iconSource: "qrc:/images/controls/users.svg"
                    text: qsTr("Telegram group")
                    value: "@wgmategroup"
                    showArrow: false

                    onClicked: Qt.openUrlExternally("https://t.me/wgmategroup")
                }

                SettingsRow {
                    iconSource: "qrc:/images/controls/headphones.svg"
                    text: qsTr("Support")
                    value: "@wgmatesupport"
                    showArrow: false

                    onClicked: Qt.openUrlExternally("https://t.me/wgmatesupport")
                }
            }

            SettingsGroup {
                title: qsTr("Open source")

                SettingsRow {
                    iconSource: "qrc:/images/controls/code.svg"
                    text: qsTr("%1 source code").arg(Qt.application.name)

                    onClicked: Qt.openUrlExternally("https://github.com/Mate-Panel/wg-mate-client")
                }

                SettingsRow {
                    iconSource: "qrc:/images/controls/github.svg"
                    text: qsTr("Based on AmneziaVPN")

                    onClicked: Qt.openUrlExternally("https://github.com/amnezia-vpn/amnezia-client")
                }

                SettingsRow {
                    iconSource: "qrc:/images/controls/shield-check.svg"
                    text: qsTr("GNU GPL version 3 license")

                    onClicked: Qt.openUrlExternally("https://www.gnu.org/licenses/gpl-3.0.html")
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                Layout.rightMargin: 4
                horizontalAlignment: Text.AlignLeft
                wrapMode: Text.WordWrap
                lineHeight: 1.25
                text: qsTr("%1 is built on the open-source AmneziaVPN client and is distributed under the GNU General Public License version 3. It has been modified by the %1 team since December 2026, and its complete source code is available in our repository.").arg(Qt.application.name)
                color: "#8B8B94"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 12
            }
        }
    }
}
