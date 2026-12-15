import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl

import Style 1.0

Item {
    id: root

    property string title
    default property alias actions: actionsRow.data

    implicitHeight: 52

    TopBarButton {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter

        iconSource: "qrc:/images/controls/arrow-left.svg"
        Accessible.name: qsTr("Back")

        onClicked: PageController.closePage()
    }

    Text {
        anchors.centerIn: parent
        width: parent.width - 2 * Math.max(54, actionsRow.width + 10)
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: root.title
        color: "#F4F4F5"
        font.family: AmneziaStyle.fontFamily
        font.pixelSize: 16
        font.weight: Font.Bold
    }

    Row {
        id: actionsRow

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
    }
}
