import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
import QtQuick.Layouts

import PageEnum 1.0
import AvailableLanguageEnum 1.0
import Style 1.0

import "../Controls2"
import "../Config"

Drawer {
    id: root

    signal logoutRequested()

    property string username

    edge: AmneziaStyle.isRightToLeft ? Qt.RightEdge : Qt.LeftEdge
    width: Math.min(parent.width * 0.82, 320)
    height: parent.height
    dragMargin: 0
    topPadding: 0
    bottomPadding: 0

    background: Rectangle {
        color: "#131318"
    }

    onAboutToShow: {
        const subscriptions = PanelLoginController.savedSubscriptions()
        root.username = subscriptions.length > 0 ? subscriptions[0].username : ""
    }

    function openPage(page) {
        root.close()
        PageController.goToPage(page)
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: PageController.safeAreaTopMargin + 16
        anchors.bottomMargin: PageController.safeAreaBottomMargin + 4
        anchors.leftMargin: 12
        anchors.rightMargin: 12

        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            Layout.bottomMargin: 20
            spacing: 12

            Rectangle {
                Layout.preferredWidth: 48
                Layout.preferredHeight: 48
                radius: 14
                color: "#1E1E25"

                Image {
                    anchors.centerIn: parent
                    width: 66
                    height: 66
                    source: "qrc:/images/matelinkMark.svg"
                    sourceSize: Qt.size(66, 66)
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignLeft
                    text: Qt.application.name
                    color: "#F4F4F5"
                    font.family: AmneziaStyle.fontFamily
                    font.pixelSize: 18
                    font.weight: Font.ExtraBold
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignLeft
                    text: qsTr("Version %1").arg(SettingsController.getAppVersion().split(" ")[0])
                    color: "#A1A1AA"
                    font.family: AmneziaStyle.fontFamily
                    font.pixelSize: 12
                }
            }
        }

        AbstractButton {
            id: accountButton

            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            Layout.bottomMargin: 12
            Layout.preferredHeight: 60

            visible: root.username !== ""
            leftPadding: 12
            rightPadding: 12

            Accessible.name: qsTr("Account")

            background: Rectangle {
                radius: 16
                color: accountButton.down ? "#26262E" : "#1E1E25"
            }

            contentItem: RowLayout {
                spacing: 12

                Rectangle {
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36
                    radius: 18
                    color: "#29FB923C"

                    Text {
                        anchors.centerIn: parent
                        text: root.username.charAt(0).toUpperCase()
                        color: "#FDBA74"
                        font.family: AmneziaStyle.fontFamily
                        font.pixelSize: 16
                        font.weight: Font.Bold
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignLeft
                        text: qsTr("Account")
                        color: "#A1A1AA"
                        font.family: AmneziaStyle.fontFamily
                        font.pixelSize: 12
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignLeft
                        elide: Text.ElideRight
                        text: root.username
                        textFormat: Text.PlainText
                        color: "#F4F4F5"
                        font.family: AmneziaStyle.fontFamily
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                    }
                }

                IconImage {
                    Layout.preferredWidth: 18
                    Layout.preferredHeight: 18
                    source: "qrc:/images/controls/chevron-right.svg"
                    sourceSize: Qt.size(18, 18)
                    rotation: AmneziaStyle.isRightToLeft ? 180 : 0
                    color: "#8B8B94"
                }
            }

            onClicked: root.openPage(PageEnum.PageSettingsAccount)
        }

        SettingsRow {
            showSeparator: false
            iconSource: "qrc:/images/controls/settings-2.svg"
            text: qsTr("Settings")

            onClicked: root.openPage(PageEnum.PageSettings)
        }

        SettingsRow {
            showSeparator: false
            iconSource: "qrc:/images/controls/info.svg"
            text: qsTr("About us")

            onClicked: root.openPage(PageEnum.PageSettingsAbout)
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.margins: 12
            Layout.preferredHeight: 1
            color: "#23232B"
        }

        SettingsRow {
            showSeparator: false
            showArrow: false
            destructive: true
            iconSource: "qrc:/images/controls/log-out.svg"
            text: qsTr("Sign out")

            onClicked: {
                root.close()
                root.logoutRequested()
            }
        }

        SettingsRow {
            showSeparator: false
            showArrow: false
            visible: GC.isDesktop()
            iconSource: "qrc:/images/controls/x-circle.svg"
            text: qsTr("Close application")

            onClicked: PageController.closeApplication()
        }

        Item {
            Layout.fillHeight: true
        }

        SettingsRow {
            Layout.bottomMargin: 8
            showSeparator: false
            visible: UpdateNoticeController.version !== ""
            iconSource: "qrc:/images/controls/download.svg"
            text: qsTr("Download version %1").arg(UpdateNoticeController.version)

            onClicked: {
                root.close()
                UpdateNoticeController.openDownloadPage()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            spacing: 8

            IconImage {
                Layout.preferredWidth: 18
                Layout.preferredHeight: 18
                source: "qrc:/images/controls/globe-2.svg"
                sourceSize: Qt.size(18, 18)
                color: "#A1A1AA"
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignLeft
                text: qsTr("App language")
                color: "#A1A1AA"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 13
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 10
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            Layout.preferredHeight: 46
            radius: 15
            color: "#1E1E25"

            RowLayout {
                anchors.fill: parent
                anchors.margins: 4
                spacing: 4

                Repeater {
                    model: [
                        { name: "فارسی", language: AvailableLanguageEnum.Persian },
                        { name: "English", language: AvailableLanguageEnum.English }
                    ]

                    AbstractButton {
                        id: languageButton

                        readonly property bool current: LanguageUiController.currentLanguageIndex === modelData.language

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1

                        Accessible.name: modelData.name

                        background: Rectangle {
                            radius: 11
                            color: languageButton.current ? "#FB923C" : "transparent"
                        }

                        contentItem: Text {
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: modelData.name
                            color: languageButton.current ? "#1C0D02" : "#A1A1AA"
                            font.family: "Vazirmatn"
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }

                        onClicked: {
                            if (!languageButton.current) {
                                root.close()
                                Dialogs.languageChangeRequested(modelData.language)
                            }
                        }
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            Layout.topMargin: 12

            horizontalAlignment: Text.AlignHCenter
            text: "Powered by WG-Mate"
            color: "#A1A1AA"
            font.family: AmneziaStyle.fontFamily
            font.pixelSize: 12
        }
    }
}
