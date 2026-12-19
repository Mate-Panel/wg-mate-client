import QtQuick
import QtQuick.Controls.Basic

ListView {
    id: root

    ScrollBar.vertical: ScrollBarType {}

    clip: true
    boundsBehavior: Flickable.StopAtBounds

    interactive: root.orientation === ListView.Vertical
                 ? root.contentHeight + root.topMargin + root.bottomMargin > root.height
                 : root.contentWidth + root.leftMargin + root.rightMargin > root.width
}
