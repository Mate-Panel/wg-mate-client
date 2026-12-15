import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
import QtQuick.Layouts

import QtCore

import SortFilterProxyModel 0.2

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Config"
import "../Components"

PageType {
    id: root

    readonly property bool serverHasOwnSplitTunneling: ServersUiController.isDefaultServerDefaultContainerHasSplitTunneling
    readonly property bool pageEnabled: !ConnectionController.isConnected && !serverHasOwnSplitTunneling

    function addSite(text) {
        if (text === "") {
            return
        }
        PageController.showBusyIndicator(true)
        IpSplitTunnelingController.addSite(text)
        PageController.showBusyIndicator(false)
    }

    function importSites(replaceExistingSites) {
        moreActionsMenu.close()
        const fileName = SystemController.getFileName(qsTr("Open sites file"), qsTr("Sites files (*.json)"))
        if (fileName === "") {
            return
        }
        PageController.showBusyIndicator(true)
        IpSplitTunnelingController.importSites(fileName, replaceExistingSites)
        PageController.showBusyIndicator(false)
    }

    function exportSites() {
        moreActionsMenu.close()
        const fileName = GC.isMobile() ? "matelink_sites.json"
                                       : SystemController.getFileName(qsTr("Save site list"),
                                                                      qsTr("Sites files (*.json)"),
                                                                      StandardPaths.standardLocations(StandardPaths.DocumentsLocation) + "/matelink_sites",
                                                                      true,
                                                                      ".json")
        if (fileName === "") {
            return
        }
        PageController.showBusyIndicator(true)
        IpSplitTunnelingController.exportSites(fileName)
        PageController.showBusyIndicator(false)
    }

    Connections {
        target: IpSplitTunnelingController

        function onFinished(message) {
            PageController.showNotificationMessage(message)
        }

        function onErrorOccurred(errorMessage) {
            PageController.showErrorMessage(errorMessage)
        }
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

        title: qsTr("Split by site")

        TopBarButton {
            id: moreButton

            enabled: root.pageEnabled
            iconSource: "qrc:/images/controls/more-vertical.svg"
            Accessible.name: qsTr("More options")

            onClicked: moreActionsMenu.openBelow(moreButton)
        }
    }

    ListViewType {
        id: listView

        anchors.top: topBar.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: PageController.imeHeight

        bottomMargin: 24 + PageController.safeAreaBottomMargin

        model: SortFilterProxyModel {
            id: sitesModel

            property string searchText

            sourceModel: IpSplitTunnelingModel
            filters: [
                AnyOf {
                    RegExpFilter {
                        roleName: "url"
                        pattern: ".*" + sitesModel.searchText + ".*"
                        caseSensitivity: Qt.CaseInsensitive
                    }
                    RegExpFilter {
                        roleName: "ip"
                        pattern: ".*" + sitesModel.searchText + ".*"
                        caseSensitivity: Qt.CaseInsensitive
                    }
                }
            ]
        }

        header: Item {
            width: listView.width
            height: headerColumn.implicitHeight + 20

            ColumnLayout {
                id: headerColumn

                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.topMargin: 12
                anchors.leftMargin: 20
                anchors.rightMargin: 20

                spacing: 20

                SettingsGroup {
                    SettingsRow {
                        enabled: root.pageEnabled
                        text: qsTr("Split tunneling")
                        note: root.serverHasOwnSplitTunneling ? qsTr("This server sets its own split tunneling")
                                                              : qsTr("Can be changed only while the VPN is off")
                        isSwitch: true
                        switchedOn: IpSplitTunnelingController.isSplitTunnelingEnabled

                        onClicked: IpSplitTunnelingController.toggleSplitTunneling(!IpSplitTunnelingController.isSplitTunnelingEnabled)
                    }
                }

                SettingsGroup {
                    title: qsTr("Which sites go through the VPN?")

                    SettingsRow {
                        enabled: root.pageEnabled
                        text: qsTr("Only the sites in this list")
                        note: qsTr("Other sites use your normal internet")
                        isRadio: true
                        switchedOn: IpSplitTunnelingController.routeMode !== 2

                        onClicked: IpSplitTunnelingController.routeMode = 1
                    }

                    SettingsRow {
                        enabled: root.pageEnabled
                        text: qsTr("All sites except this list")
                        note: qsTr("Sites in the list use your normal internet")
                        isRadio: true
                        switchedOn: IpSplitTunnelingController.routeMode === 2

                        onClicked: IpSplitTunnelingController.routeMode = 2
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 54

                    enabled: root.pageEnabled
                    opacity: enabled ? 1 : 0.4
                    radius: 16
                    color: "#18181D"
                    border.color: siteField.activeFocus ? "#FB923C" : "#2E2E37"

                    TextField {
                        id: siteField

                        anchors.left: parent.left
                        anchors.right: addButton.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom

                        leftPadding: 16
                        rightPadding: 16
                        verticalAlignment: TextInput.AlignVCenter
                        placeholderText: qsTr("Website or IP address")
                        placeholderTextColor: "#8B8B94"
                        color: "#F4F4F5"
                        selectionColor: "#7C4A22"
                        font.family: AmneziaStyle.fontFamily
                        font.pixelSize: 15
                        inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhUrlCharactersOnly | Qt.ImhNoPredictiveText
                        background: null

                        onTextChanged: sitesModel.searchText = text
                        onAccepted: addButton.clicked()
                    }

                    Button {
                        id: addButton

                        anchors.right: parent.right
                        anchors.rightMargin: 5
                        anchors.verticalCenter: parent.verticalCenter
                        width: 44
                        height: 44

                        Accessible.name: qsTr("Add")

                        background: Rectangle {
                            radius: 12
                            color: addButton.down ? "#F97316" : "#FB923C"
                        }

                        contentItem: Item {
                            IconImage {
                                anchors.centerIn: parent
                                width: 20
                                height: 20
                                source: "qrc:/images/controls/plus.svg"
                                sourceSize: Qt.size(20, 20)
                                color: "#1C0D02"
                            }
                        }

                        onClicked: {
                            const site = siteField.text.trim()
                            siteField.clear()
                            siteField.focus = false
                            root.addSite(site)
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    horizontalAlignment: Text.AlignLeft
                    text: listView.count === 0 ? qsTr("No sites in the list") : qsTr("Sites in the list: %1").arg(listView.count)
                    color: "#A1A1AA"
                    font.family: AmneziaStyle.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }
            }
        }

        delegate: ListEntryRow {
            x: 20
            width: listView.width - 40

            enabled: root.pageEnabled
            title: url
            note: ip
            isFirst: index === 0
            isLast: index === listView.count - 1

            onRemoveRequested: IpSplitTunnelingController.removeSite(sitesModel.mapToSource(index))
        }
    }

    PopupMenuType {
        id: moreActionsMenu

        PopupMenuItemType {
            text: qsTr("Add sites from a file")

            onClicked: root.importSites(false)
        }

        PopupMenuItemType {
            text: qsTr("Replace the list from a file")

            onClicked: root.importSites(true)
        }

        PopupMenuItemType {
            text: qsTr("Save site list")

            onClicked: root.exportSites()
        }

        PopupMenuSeparatorType {}

        PopupMenuItemType {
            text: qsTr("Clear site list")
            destructive: true

            onClicked: {
                moreActionsMenu.close()
                Dialogs.askQuestion(qsTr("Clear site list?"), qsTr("All sites will be removed from the list."),
                                    qsTr("Clear"), qsTr("Cancel"), function() {
                    PageController.showBusyIndicator(true)
                    IpSplitTunnelingController.removeSites()
                    PageController.showBusyIndicator(false)
                }, function() {})
            }
        }
    }
}
