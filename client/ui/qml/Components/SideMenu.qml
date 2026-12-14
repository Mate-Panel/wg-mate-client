import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import PageEnum 1.0
import AvailableLanguageEnum 1.0
import Style 1.0

import "../Controls2"
import "../Controls2/TextTypes"
import "../Config"

Drawer {
    id: root

    edge: Qt.application.layoutDirection === Qt.RightToLeft ? Qt.RightEdge : Qt.LeftEdge
    width: Math.min(parent.width * 0.8, 320)
    height: parent.height
    dragMargin: 0

    background: Rectangle {
        color: AmneziaStyle.color.bgSurface
    }

    function openPage(page) {
        root.close()
        PageController.goToPage(page)
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: PageController.safeAreaTopMargin + 16

        spacing: 0

        H2TextType {
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Layout.bottomMargin: 16

            text: qsTr("Settings")
        }

        ListItemType {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8

            text: qsTr("Language")
            subtitle: LanguageUiController.currentLanguageName
            icon.source: "qrc:/images/controls/globe-2.svg"

            onClicked: LanguageUiController.changeLanguage(LanguageUiController.currentLanguageIndex === AvailableLanguageEnum.Persian
                                                           ? AvailableLanguageEnum.English
                                                           : AvailableLanguageEnum.Persian)
        }

        ListItemType {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8

            text: qsTr("Servers")
            icon.source: "qrc:/images/controls/server.svg"

            onClicked: root.openPage(PageEnum.PageSettingsServersList)
        }

        ListItemType {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8

            text: qsTr("Connection")
            icon.source: "qrc:/images/controls/radio.svg"

            onClicked: root.openPage(PageEnum.PageSettingsConnection)
        }

        ListItemType {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8

            text: qsTr("Application")
            icon.source: "qrc:/images/controls/app.svg"

            onClicked: root.openPage(PageEnum.PageSettingsApplication)
        }

        ListItemType {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8

            text: qsTr("Backup")
            icon.source: "qrc:/images/controls/save.svg"

            onClicked: root.openPage(PageEnum.PageSettingsBackup)
        }

        ListItemType {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8

            text: qsTr("About AmneziaVPN")
            icon.source: "qrc:/images/controls/amnezia.svg"

            onClicked: root.openPage(PageEnum.PageSettingsAbout)
        }

        ListItemType {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.rightMargin: 8

            visible: GC.isDesktop()

            text: qsTr("Close application")
            icon.source: "qrc:/images/controls/x-circle.svg"

            onClicked: PageController.closeApplication()
        }

        Item {
            Layout.fillHeight: true
        }
    }
}
