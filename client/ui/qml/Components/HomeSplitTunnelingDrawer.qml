import QtQuick
import QtQuick.Layouts

import PageEnum 1.0
import Style 1.0

import "../Controls2"

SheetType {
    id: root

    defaultColor: "#18181D"
    borderColor: "#2A2A33"
    expandedHeight: content.implicitHeight + 44 + PageController.safeAreaBottomMargin

    function openPage(page) {
        root.close()
        PageController.goToPage(page)
    }

    ColumnLayout {
        id: content

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 16
        anchors.leftMargin: 20
        anchors.rightMargin: 20

        spacing: 6

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignLeft
            text: qsTr("Split tunneling")
            color: "#F4F4F5"
            font.family: AmneziaStyle.fontFamily
            font.pixelSize: 20
            font.weight: Font.ExtraBold
        }

        Text {
            Layout.fillWidth: true
            Layout.bottomMargin: 10
            horizontalAlignment: Text.AlignLeft
            wrapMode: Text.WordWrap
            text: ServersUiController.isDefaultServerDefaultContainerHasSplitTunneling
                  ? qsTr("This server sets its own split tunneling, so the site list has no effect.")
                  : qsTr("Choose which sites and apps go through the VPN.")
            color: "#A1A1AA"
            font.family: AmneziaStyle.fontFamily
            font.pixelSize: 13
        }

        SettingsGroup {
            SettingsRow {
                iconSource: "qrc:/images/controls/globe-2.svg"
                text: qsTr("Split by site")
                value: IpSplitTunnelingController.isSplitTunnelingEnabled ? qsTr("On") : qsTr("Off")

                onClicked: root.openPage(PageEnum.PageSettingsSplitTunneling)
            }

            SettingsRow {
                visible: Qt.platform.os === "windows" || Qt.platform.os === "android"
                iconSource: "qrc:/images/controls/app.svg"
                text: qsTr("Split by app")
                value: AppSplitTunnelingController.isSplitTunnelingEnabled ? qsTr("On") : qsTr("Off")

                onClicked: root.openPage(PageEnum.PageSettingsAppSplitTunneling)
            }
        }
    }
}
