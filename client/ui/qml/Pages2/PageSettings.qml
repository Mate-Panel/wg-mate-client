import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QtCore

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Config"
import "../Components"

PageType {
    id: root

    property bool isRestoringBackup: false

    function stateText(enabled) {
        return enabled ? qsTr("On") : qsTr("Off")
    }

    function saveBackup() {
        const fileName = GC.isMobile() ? "Matelink.backup"
                                       : SystemController.getFileName(qsTr("Save backup file"),
                                                                      qsTr("Backup files (*.backup)"),
                                                                      StandardPaths.standardLocations(StandardPaths.DocumentsLocation) + "/Matelink",
                                                                      true,
                                                                      ".backup")
        if (fileName === "") {
            return
        }
        PageController.showBusyIndicator(true)
        SettingsController.backupAppConfig(fileName)
        PageController.showBusyIndicator(false)
        PageController.showNotificationMessage(qsTr("Backup file saved"))
    }

    function restoreBackup(filePath) {
        if (root.isRestoringBackup) {
            return
        }

        Dialogs.askQuestion(qsTr("Import settings from a backup file?"), qsTr("All current settings will be reset"),
                            qsTr("Continue"), qsTr("Cancel"), function() {
            if (ConnectionController.isConnected) {
                PageController.showNotificationMessage(qsTr("Cannot restore backup settings during active connection"))
                return
            }
            root.isRestoringBackup = true
            PageController.showBusyIndicator(true)
            Qt.callLater(function() {
                SettingsController.restoreAppConfig(filePath)
                PageController.showBusyIndicator(false)
                root.isRestoringBackup = false
            })
        }, function() {})
    }

    Connections {
        target: SettingsController

        function onImportBackupFromOutside(filePath) {
            root.restoreBackup(filePath)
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

        title: qsTr("Settings")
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

            SettingsGroup {
                title: qsTr("Connection")

                SettingsRow {
                    iconSource: "qrc:/images/controls/globe-2.svg"
                    text: qsTr("Split by site")
                    value: root.stateText(IpSplitTunnelingController.isSplitTunnelingEnabled)

                    onClicked: PageController.goToPage(PageEnum.PageSettingsSplitTunneling)
                }

                SettingsRow {
                    visible: Qt.platform.os === "windows" || Qt.platform.os === "android"
                    iconSource: "qrc:/images/controls/app.svg"
                    text: qsTr("Split by app")
                    value: root.stateText(AppSplitTunnelingController.isSplitTunnelingEnabled)

                    onClicked: PageController.goToPage(PageEnum.PageSettingsAppSplitTunneling)
                }

                SettingsRow {
                    iconSource: "qrc:/images/controls/server.svg"
                    text: qsTr("DNS server")
                    value: SettingsController.primaryDns

                    onClicked: PageController.goToPage(PageEnum.PageSettingsDns)
                }

                SettingsRow {
                    visible: !GC.isMobile()
                    iconSource: "qrc:/images/controls/shield-check.svg"
                    text: qsTr("KillSwitch")

                    onClicked: PageController.goToPage(PageEnum.PageSettingsKillSwitch)
                }
            }

            SettingsGroup {
                title: qsTr("Application")

                SettingsRow {
                    visible: Qt.platform.os === "android"
                    iconSource: "qrc:/images/controls/bell.svg"
                    text: qsTr("Connection notification")
                    value: root.stateText(SettingsController.isNotificationPermissionGranted)
                    showArrow: !SettingsController.isNotificationPermissionGranted
                    interactive: showArrow

                    onClicked: {
                        if (interactive) {
                            SettingsController.requestNotificationPermission()
                        }
                    }
                }

                SettingsRow {
                    visible: GC.isMobile()
                    iconSource: "qrc:/images/controls/screenshot.svg"
                    text: qsTr("Allow screenshots")
                    isSwitch: true
                    switchedOn: SettingsController.isScreenshotsEnabled()

                    onClicked: {
                        switchedOn = !switchedOn
                        SettingsController.toggleScreenshotsEnabled(switchedOn)
                    }
                }

                SettingsRow {
                    visible: !GC.isMobile()
                    iconSource: "qrc:/images/controls/power.svg"
                    text: qsTr("Auto start")
                    isSwitch: true
                    switchedOn: SettingsController.autoStartEnabled

                    onClicked: SettingsController.toggleAutoStart(!SettingsController.autoStartEnabled)
                }

                SettingsRow {
                    visible: !GC.isMobile()
                    iconSource: "qrc:/images/controls/radio.svg"
                    text: qsTr("Auto connect")
                    isSwitch: true
                    switchedOn: SettingsController.isAutoConnectEnabled()

                    onClicked: {
                        switchedOn = !switchedOn
                        SettingsController.toggleAutoConnect(switchedOn)
                    }
                }

                SettingsRow {
                    visible: !GC.isMobile()
                    enabled: SettingsController.autoStartEnabled
                    iconSource: "qrc:/images/controls/monitor.svg"
                    text: qsTr("Start minimized")
                    isSwitch: true
                    switchedOn: SettingsController.autoStartEnabled && SettingsController.startMinimized

                    onClicked: SettingsController.toggleStartMinimized(!SettingsController.startMinimized)
                }

                SettingsRow {
                    iconSource: "qrc:/images/controls/file-text.svg"
                    text: qsTr("Logs")
                    value: root.stateText(SettingsController.isLoggingEnabled)

                    onClicked: PageController.goToPage(PageEnum.PageSettingsLogging)
                }
            }

            SettingsGroup {
                title: qsTr("Backup")

                SettingsRow {
                    iconSource: "qrc:/images/controls/download.svg"
                    text: qsTr("Save a backup")
                    showArrow: false

                    onClicked: Dialogs.askQuestion(qsTr("Save a backup?"),
                                                   qsTr("The backup file contains the private keys of all your servers. Keep it in a safe place."),
                                                   qsTr("Save"), qsTr("Cancel"), root.saveBackup, function() {})
                }

                SettingsRow {
                    iconSource: "qrc:/images/controls/upload.svg"
                    text: qsTr("Restore from backup")
                    showArrow: false

                    onClicked: {
                        const filePath = SystemController.getFileName(qsTr("Open backup file"), qsTr("Backup files (*.backup)"))
                        if (filePath !== "") {
                            root.restoreBackup(filePath)
                        }
                    }
                }
            }
        }
    }
}
