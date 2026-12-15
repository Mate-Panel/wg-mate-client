import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

TabBar {
    id: root

    implicitWidth: 0

    topPadding: 8
    bottomPadding: 8 + PageController.safeAreaBottomMargin
    leftPadding: 20
    rightPadding: 20

    contentItem: RowLayout {
        spacing: 8

        Repeater {
            model: root.contentModel
        }
    }

    background: Rectangle {
        color: "#131318"

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right

            height: 1
            color: "#1F1F26"
        }
    }
}
