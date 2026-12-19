import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

import AvailableLanguageEnum 1.0
import Style 1.0

import "../Config"

Rectangle {
    id: root

    signal switched()

    implicitHeight: 46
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
                        root.switched()
                        Dialogs.languageChangeRequested(modelData.language)
                    }
                }
            }
        }
    }
}
