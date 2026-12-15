import QtQuick
import QtQuick.Controls.impl

Item {
    id: root

    property string code
    property bool automatic: false

    implicitWidth: 40
    implicitHeight: 40

    Rectangle {
        anchors.fill: parent
        visible: flag.status !== Image.Ready
        radius: width / 2
        color: root.automatic ? "#2B2018" : "#26262E"

        IconImage {
            anchors.centerIn: parent
            width: root.width / 2
            height: width
            source: root.automatic ? "qrc:/images/controls/bolt.svg" : "qrc:/images/controls/globe-2.svg"
            sourceSize: Qt.size(width, height)
            color: root.automatic ? "#FDBA74" : "#A1A1AA"
        }
    }

    Image {
        id: flag

        anchors.fill: parent
        source: root.automatic || root.code === "" ? "" : "qrc:/images/flags/" + root.code + ".svg"
        sourceSize: Qt.size(width, height)
    }
}
