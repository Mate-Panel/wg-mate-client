import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
import QtQuick.Layouts

import SortFilterProxyModel 0.2

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Config"
import "../Components"

PageType {
    id: root

    readonly property bool pageEnabled: !ConnectionController.isConnected

    function addApp() {
        if (Qt.platform.os !== "windows") {
            installedAppsDrawer.open()
            return
        }
        const fileName = SystemController.getFileName(qsTr("Open executable file"), qsTr("Executable files (*.*)"))
        if (fileName !== "") {
            AppSplitTunnelingController.addApp(fileName)
        }
    }

    Connections {
        target: AppSplitTunnelingController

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

        title: qsTr("Split by app")
    }

    ListViewType {
        id: listView

        anchors.top: topBar.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        bottomMargin: 24 + PageController.safeAreaBottomMargin

        model: SortFilterProxyModel {
            id: appsModel

            sourceModel: AppSplitTunnelingModel
            sorters: [
                RoleSorter { roleName: "appPath"; sortOrder: Qt.AscendingOrder }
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
                        note: qsTr("Can be changed only while the VPN is off")
                        isSwitch: true
                        switchedOn: AppSplitTunnelingController.isSplitTunnelingEnabled

                        onClicked: AppSplitTunnelingController.toggleSplitTunneling(!AppSplitTunnelingController.isSplitTunnelingEnabled)
                    }
                }

                SettingsGroup {
                    title: qsTr("Which apps go through the VPN?")

                    SettingsRow {
                        visible: Qt.platform.os === "android"
                        enabled: root.pageEnabled
                        text: qsTr("Only the apps in this list")
                        note: qsTr("Other apps use your normal internet")
                        isRadio: true
                        switchedOn: AppSplitTunnelingController.routeMode !== 2

                        onClicked: AppSplitTunnelingController.routeMode = 1
                    }

                    SettingsRow {
                        enabled: root.pageEnabled
                        text: qsTr("All apps except this list")
                        note: qsTr("Apps in the list use your normal internet")
                        isRadio: true
                        switchedOn: AppSplitTunnelingController.routeMode === 2

                        onClicked: AppSplitTunnelingController.routeMode = 2
                    }
                }

                Button {
                    id: addButton

                    Layout.fillWidth: true
                    Layout.preferredHeight: 54

                    enabled: root.pageEnabled
                    opacity: enabled ? 1 : 0.4

                    background: Rectangle {
                        radius: 16
                        color: addButton.down ? "#18181D" : "transparent"
                        border.color: "#2E2E37"
                    }

                    contentItem: Item {
                        Row {
                            anchors.centerIn: parent
                            spacing: 10

                            IconImage {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 20
                                height: 20
                                source: "qrc:/images/controls/plus.svg"
                                sourceSize: Qt.size(20, 20)
                                color: "#FB923C"
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: qsTr("Add apps")
                                color: "#F4F4F5"
                                font.family: AmneziaStyle.fontFamily
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                            }
                        }
                    }

                    onClicked: root.addApp()
                }

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    horizontalAlignment: Text.AlignLeft
                    text: listView.count === 0 ? qsTr("No apps in the list") : qsTr("Apps in the list: %1").arg(listView.count)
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
            title: appPath
            showLetter: true
            isFirst: index === 0
            isLast: index === listView.count - 1

            onRemoveRequested: AppSplitTunnelingController.removeApp(appsModel.mapToSource(index))
        }
    }

    InstalledAppsDrawer {
        id: installedAppsDrawer
    }
}
