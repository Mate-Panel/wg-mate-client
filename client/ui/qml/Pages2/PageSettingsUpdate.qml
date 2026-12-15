import QtQuick
import QtQuick.Layouts

import Style 1.0

import "./"
import "../Controls2"
import "../Components"

PageType {
    id: root

    property bool checkFailed: false

    readonly property bool available: UpdateNoticeController.version !== ""
    readonly property string statusText: {
        if (UpdateNoticeController.checking) {
            return qsTr("Checking for a new version…")
        }
        if (UpdateNoticeController.downloading) {
            return qsTr("Downloading… %1%").arg(root.localDigits(String(Math.floor(UpdateNoticeController.progress * 100))))
        }
        if (root.available) {
            return qsTr("Version %1 is available").arg(UpdateNoticeController.version)
        }
        return root.checkFailed ? qsTr("Could not check for a new version. Check your internet connection.")
                                : qsTr("You have the latest version")
    }

    function localDigits(text) {
        return AmneziaStyle.isRightToLeft ? text.replace(/\d/g, d => "۰۱۲۳۴۵۶۷۸۹"[d]) : text
    }

    Component.onCompleted: UpdateNoticeController.check()

    Connections {
        target: UpdateNoticeController

        function onCheckFinished(success) {
            root.checkFailed = !success
        }

        function onDownloadFailed() {
            PageController.showErrorMessage(qsTr("The download failed. Check your internet connection and try again."))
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

        title: qsTr("App update")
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

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: card.implicitHeight + 40
                radius: 20
                color: "#16161B"
                border.color: "#23232B"

                ColumnLayout {
                    id: card

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 20
                    anchors.rightMargin: 20

                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignLeft
                        wrapMode: Text.WordWrap
                        text: root.statusText
                        color: "#F4F4F5"
                        font.family: AmneziaStyle.fontFamily
                        font.pixelSize: 17
                        font.weight: Font.Bold
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignLeft
                        text: qsTr("Your version: %1").arg(SettingsController.getAppVersion().split(" ")[0])
                        color: "#A1A1AA"
                        font.family: AmneziaStyle.fontFamily
                        font.pixelSize: 14
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.topMargin: 8
                        Layout.preferredHeight: 6
                        visible: UpdateNoticeController.downloading
                        radius: 3
                        color: "#26262E"

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: parent.width * UpdateNoticeController.progress
                            radius: 3
                            color: "#FB923C"
                        }
                    }
                }
            }

            ButtonType {
                Layout.fillWidth: true

                variant: UpdateNoticeController.downloading || !root.available ? ButtonType.Secondary : ButtonType.Primary
                enabled: !UpdateNoticeController.checking
                text: {
                    if (UpdateNoticeController.downloading) {
                        return qsTr("Cancel")
                    }
                    if (!root.available) {
                        return qsTr("Check again")
                    }
                    if (!UpdateNoticeController.canInstall) {
                        return qsTr("Open the download page")
                    }
                    return UpdateNoticeController.ready ? qsTr("Install") : qsTr("Download and install")
                }

                onClicked: {
                    if (UpdateNoticeController.downloading) {
                        UpdateNoticeController.cancelDownload()
                    } else if (!root.available) {
                        UpdateNoticeController.check()
                    } else if (!UpdateNoticeController.canInstall) {
                        UpdateNoticeController.openDownloadPage()
                    } else if (UpdateNoticeController.ready) {
                        UpdateNoticeController.install()
                    } else {
                        UpdateNoticeController.download()
                    }
                }
            }

            PageNote {
                visible: root.available && UpdateNoticeController.canInstall
                text: qsTr("The VPN disconnects during the installation. The first time, your phone asks you to allow Matelink to install apps.")
            }

            SettingsGroup {
                SettingsRow {
                    enabled: !UpdateNoticeController.checking && !UpdateNoticeController.downloading
                    text: qsTr("Get test versions")
                    note: qsTr("New features sooner, may have problems")
                    isSwitch: true
                    switchedOn: UpdateNoticeController.testVersions

                    onClicked: UpdateNoticeController.testVersions = !UpdateNoticeController.testVersions
                }
            }
        }
    }
}
