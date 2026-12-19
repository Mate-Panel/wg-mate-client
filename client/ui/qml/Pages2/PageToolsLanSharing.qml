import QtQuick
import QtQuick.Layouts

import "./"
import "../Controls2"
import "../Components"

PageType {
    id: root

    Component.onCompleted: ToolsController.refresh()

    Connections {
        target: Qt.application

        function onStateChanged() {
            if (Qt.application.state === Qt.ApplicationActive) {
                ToolsController.refresh()
            }
        }
    }

    Timer {
        interval: 3000
        repeat: true
        running: ToolsController.lanSharing && Qt.application.state === Qt.ApplicationActive
        onTriggered: ToolsController.refresh()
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

        title: qsTr("Share over hotspot")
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
                text: qsTr("Let your laptop, TV or another phone use this phone's VPN.")
            }

            SettingsGroup {
                SettingsRow {
                    iconSource: "qrc:/images/controls/wifi.svg"
                    text: qsTr("Sharing")
                    note: !ToolsController.lanSharing || ConnectionController.isConnected ? "" : qsTr("Starts when the VPN connects")
                    isSwitch: true
                    switchedOn: ToolsController.lanSharing

                    onClicked: ToolsController.lanSharing = !ToolsController.lanSharing
                }
            }

            SettingsGroup {
                visible: ToolsController.lanSharing
                title: qsTr("Proxy settings")

                Repeater {
                    model: ToolsController.lanAddresses

                    SettingsRow {
                        text: qsTr("Address")
                        value: modelData
                        interactive: false
                        showArrow: false
                    }
                }

                SettingsRow {
                    visible: ToolsController.lanAddresses.length === 0
                    text: qsTr("Address")
                    value: qsTr("Turn on hotspot or Wi-Fi")
                    interactive: false
                    showArrow: false
                }

                SettingsRow {
                    text: qsTr("Port")
                    value: ToolsController.lanPort
                    interactive: false
                    showArrow: false
                }
            }

            StepList {
                steps: [
                    qsTr("Turn on this phone's hotspot, or connect both devices to the same Wi-Fi"),
                    qsTr("On the other device, open the settings of that Wi-Fi and set the proxy to manual"),
                    qsTr("Enter the address and port shown here")
                ]
            }

            PageNote {
                text: qsTr("Anyone on the same network can use it, so don't turn it on in public Wi-Fi. Games and apps that don't support a proxy won't go through the VPN.")
            }
        }
    }
}
