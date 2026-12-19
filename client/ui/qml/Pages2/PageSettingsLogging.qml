import QtQuick
import QtQuick.Controls.Basic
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

    property bool exportPending: false

    function openLog(stream) {
        LogsController.viewerStream = stream
        PageController.goToPage(PageEnum.PageSettingsLogViewer)
    }

    function saveAll() {
        const defaultName = LogsController.defaultFileName("all")
        const fileName = GC.isMobile() ? defaultName
                                       : SystemController.getFileName(qsTr("Save"),
                                                                      qsTr("Archive files (*.zip)"),
                                                                      StandardPaths.standardLocations(StandardPaths.DocumentsLocation) + "/" + defaultName,
                                                                      true,
                                                                      ".zip")
        if (fileName !== "") {
            root.exportPending = true
            LogsController.saveAll(fileName)
        }
    }

    function clearAll() {
        PageController.showBusyIndicator(true)
        SettingsController.clearLogs()
        LogsController.refreshSizes()
        PageController.showBusyIndicator(false)
        PageController.showNotificationMessage(qsTr("Logs cleared"))
    }

    Component.onCompleted: LogsController.refreshSizes()

    onVisibleChanged: {
        if (visible) {
            LogsController.refreshSizes()
        }
    }

    Connections {
        target: LogsController

        function onBusyChanged() {
            PageController.showBusyIndicator(LogsController.busy)
        }

        function onExportFinished(success, cancelled) {
            if (!root.exportPending) {
                return
            }
            root.exportPending = false
            if (success) {
                PageController.showNotificationMessage(qsTr("Logs saved"))
            } else if (!cancelled) {
                PageController.showNotificationMessage(qsTr("Could not save the logs. Try again"))
            }
        }
    }

    AlertDialogType {
        id: clearAllDialog

        headerText: qsTr("Clear all logs?")
        descriptionText: qsTr("App and connection logs will be deleted from the device and can't be restored")
        confirmButtonText: qsTr("Clear")
        role: AlertDialogType.Destructive

        onConfirmed: root.clearAll()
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

        title: qsTr("Logs")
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

            SettingsGroup {
                SettingsRow {
                    text: qsTr("Record logs")
                    note: qsTr("Turns off and clears itself after 14 days")
                    isSwitch: true
                    switchedOn: SettingsController.isLoggingEnabled

                    onClicked: SettingsController.isLoggingEnabled = !SettingsController.isLoggingEnabled
                }
            }

            SettingsGroup {
                title: qsTr("View")

                SettingsRow {
                    iconSource: "qrc:/images/controls/radio.svg"
                    text: qsTr("Connection")
                    note: qsTr("When the VPN connects and disconnects")
                    value: LogsController.tunnelLogSize

                    onClicked: root.openLog("tunnel")
                }

                SettingsRow {
                    iconSource: "qrc:/images/controls/file-text.svg"
                    text: qsTr("Application")
                    note: qsTr("What the app itself does")
                    value: LogsController.appLogSize

                    onClicked: root.openLog("app")
                }
            }

            SettingsGroup {
                SettingsRow {
                    enabled: LogsController.hasLogs
                    iconSource: "qrc:/images/controls/download.svg"
                    text: qsTr("Save all logs")
                    note: qsTr("A zip file to send to support")
                    showArrow: false

                    onClicked: root.saveAll()
                }

                SettingsRow {
                    enabled: LogsController.hasLogs
                    iconSource: "qrc:/images/controls/trash-2.svg"
                    text: qsTr("Clear logs")
                    destructive: true
                    showArrow: false

                    onClicked: clearAllDialog.open()
                }
            }
        }
    }
}
