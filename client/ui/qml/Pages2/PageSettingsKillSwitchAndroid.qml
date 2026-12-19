import QtQuick
import QtQuick.Layouts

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

        contentHeight: content.implicitHeight + 24 + PageController.safeAreaBottomMargin

        ColumnLayout {
            id: content

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 12
            anchors.leftMargin: 20
            anchors.rightMargin: 20

            spacing: 16

            PageNote {
                text: qsTr("Android can block the internet by itself whenever the VPN is off. You turn this on in your phone settings:")
            }

            StepList {
                steps: root.steps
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

                PageNote {
                    text: modelData
                }
            }
        }
    }
}
