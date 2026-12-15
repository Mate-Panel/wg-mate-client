import QtQuick
import QtQuick.Layouts

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Config"
import "../Components"

PageType {
    id: root

    Component.onCompleted: ToolsController.refresh()

    function stateText(enabled) {
        return enabled ? qsTr("On") : qsTr("Off")
    }

    Rectangle {
        anchors.fill: parent
        color: "#0E0E11"
    }

    Text {
        id: title

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: PageController.safeAreaTopMargin + 8
        anchors.leftMargin: 78
        anchors.rightMargin: 20
        height: 52

        horizontalAlignment: Text.AlignLeft
        verticalAlignment: Text.AlignVCenter
        text: qsTr("Tools")
        color: "#F4F4F5"
        font.family: AmneziaStyle.fontFamily
        font.pixelSize: 24
        font.weight: Font.ExtraBold
    }

    FlickableType {
        anchors.top: title.bottom
        anchors.topMargin: 8

        contentHeight: content.implicitHeight + 36

        ColumnLayout {
            id: content

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 12
            anchors.leftMargin: 20
            anchors.rightMargin: 20

            spacing: 20

            SettingsGroup {
                SettingsRow {
                    visible: !GC.isMobile() || Qt.platform.os === "android"
                    iconSource: "qrc:/images/controls/shield-check.svg"
                    text: qsTr("KillSwitch")
                    note: qsTr("Block the internet when the VPN drops")

                    onClicked: PageController.goToPage(GC.isMobile() ? PageEnum.PageSettingsKillSwitchAndroid : PageEnum.PageSettingsKillSwitch)
                }

                SettingsRow {
                    visible: Qt.platform.os === "windows" || Qt.platform.os === "android"
                    iconSource: "qrc:/images/controls/app.svg"
                    text: qsTr("Split by app")
                    note: qsTr("Choose apps for the VPN")
                    value: root.stateText(AppSplitTunnelingController.isSplitTunnelingEnabled)

                    onClicked: PageController.goToPage(PageEnum.PageSettingsAppSplitTunneling)
                }

                SettingsRow {
                    iconSource: "qrc:/images/controls/globe-2.svg"
                    text: qsTr("Split by site")
                    note: qsTr("Choose sites for the VPN")
                    value: root.stateText(IpSplitTunnelingController.isSplitTunnelingEnabled)

                    onClicked: PageController.goToPage(PageEnum.PageSettingsSplitTunneling)
                }

                SettingsRow {
                    iconSource: "qrc:/images/controls/server.svg"
                    text: qsTr("DNS server")
                    note: qsTr("For sites that don't open")
                    value: SettingsController.primaryDns

                    onClicked: PageController.goToPage(PageEnum.PageSettingsDns)
                }

                SettingsRow {
                    visible: Qt.platform.os === "android"
                    iconSource: "qrc:/images/controls/wifi.svg"
                    text: qsTr("Share over hotspot")
                    note: qsTr("Use this VPN on other devices")
                    value: root.stateText(ToolsController.lanSharing)

                    onClicked: PageController.goToPage(PageEnum.PageToolsLanSharing)
                }

                SettingsRow {
                    visible: ToolsController.canAddTile()
                    showArrow: false
                    iconSource: "qrc:/images/controls/plus.svg"
                    text: qsTr("Quick settings button")
                    note: qsTr("Connect from the notification shade")

                    onClicked: ToolsController.addTile()
                }
            }
        }
    }
}
