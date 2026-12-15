import QtQuick
import QtQuick.Layouts

import Style 1.0

import "./"
import "../Controls2"
import "../Components"

PageType {
    id: root

    readonly property var steps: [
        qsTr("Connect to a server once, then open the VPN settings with the button below"),
        qsTr("Tap the gear next to Matelink"),
        qsTr("Turn on “Always-on VPN” and “Block connections without VPN”")
    ]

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

        title: qsTr("KillSwitch")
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
                text: qsTr("Android can block the internet by itself whenever the VPN is off. You turn this on in your phone settings:")
                color: "#A1A1AA"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 13
            }

            SettingsGroup {
                Repeater {
                    model: root.steps

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 16
                        Layout.rightMargin: 16
                        Layout.topMargin: 14
                        Layout.bottomMargin: 14

                        spacing: 14

                        Rectangle {
                            Layout.alignment: Qt.AlignTop
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            radius: 14
                            color: "#2B1F16"

                            Text {
                                anchors.centerIn: parent
                                text: AmneziaStyle.isRightToLeft ? "۱۲۳"[index] : index + 1
                                color: "#FDBA74"
                                font.family: AmneziaStyle.fontFamily
                                font.pixelSize: 14
                                font.weight: Font.Bold
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            horizontalAlignment: Text.AlignLeft
                            wrapMode: Text.WordWrap
                            lineHeight: 1.25
                            text: modelData
                            color: "#F4F4F5"
                            font.family: AmneziaStyle.fontFamily
                            font.pixelSize: 15
                        }
                    }
                }
            }

            ButtonType {
                Layout.fillWidth: true

                text: qsTr("Open VPN settings")

                onClicked: SettingsController.openVpnSettings()
            }

            Repeater {
                model: [
                    qsTr("While this is on, nothing works without the VPN, including apps you excluded from it. To use the internet without the VPN, turn it off in the same place."),
                    qsTr("If you can't find these options, your phone doesn't support them.")
                ]

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    horizontalAlignment: Text.AlignLeft
                    wrapMode: Text.WordWrap
                    lineHeight: 1.25
                    text: modelData
                    color: "#A1A1AA"
                    font.family: AmneziaStyle.fontFamily
                    font.pixelSize: 13
                }
            }
        }
    }
}
