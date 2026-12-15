import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl

import Style 1.0

Item {
    id: root

    property string title

    implicitHeight: 52

    Button {
        id: backButton

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: 44
        height: 44

        background: Rectangle {
            radius: 14
            color: backButton.down ? "#22222A" : "#18181D"
        }

        contentItem: Item {
            IconImage {
                anchors.centerIn: parent
                width: 20
                height: 20
                source: "qrc:/images/controls/arrow-left.svg"
                sourceSize: Qt.size(20, 20)
                rotation: AmneziaStyle.isRightToLeft ? 180 : 0
                color: "#F4F4F5"
            }
        }

        Accessible.name: qsTr("Back")

        onClicked: PageController.closePage()
    }

    Text {
        anchors.centerIn: parent
        text: root.title
        color: "#F4F4F5"
        font.family: AmneziaStyle.fontFamily
        font.pixelSize: 17
        font.weight: Font.Bold
    }
}
