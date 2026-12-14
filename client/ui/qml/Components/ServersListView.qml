import QtQuick
import QtQuick.Controls

import PageEnum 1.0
import Style 1.0

import "../Controls2"

ListViewType {
    id: root

    signal serverSettingsOpened()

    leftMargin: 16
    rightMargin: 16
    bottomMargin: 16

    model: ServersModel

    function openServerSettings(serverId) {
        ServersUiController.setProcessedServerId(serverId)
        root.serverSettingsOpened()
        PageController.goToPage(PageEnum.PageSettingsServerInfo)
    }

    delegate: ServerListItem {
        width: root.width - root.leftMargin - root.rightMargin

        text: name
        subtitle: serverDescription
        subtitleColor: AmneziaStyle.color.textTertiary
        showWarning: ServersUiController.serverHasOutdatedAwgContainer(serverId)
        showSeparator: index < root.count - 1

        checked: serverId === ServersUiController.defaultServerId

        onClicked: {
            if (ConnectionController.isConnected) {
                PageController.showNotificationMessage(qsTr("Unable change server while there is an active connection"))
                return
            }

            ServersUiController.setDefaultServerAtIndex(index)
        }

        onSettingsRequested: root.openServerSettings(serverId)
    }
}
