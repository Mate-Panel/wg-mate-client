import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Style 1.0

TabBar {
    id: root

    implicitWidth: 0

    topPadding: PageController.safeAreaBottomMargin > 0 ? 0 : 4
    bottomPadding: PageController.safeAreaBottomMargin > 0 ? PageController.safeAreaBottomMargin : 4
    leftPadding: 16
    rightPadding: 16

    contentItem: RowLayout {
        spacing: 0

        Repeater {
            model: root.contentModel
        }
    }

    background: Rectangle {
        color: AmneziaStyle.color.bgSurfaceAlt

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right

            height: 1
            color: AmneziaStyle.color.borderSoft
        }
    }
}
