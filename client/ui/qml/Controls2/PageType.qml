import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

import Style 1.0

import "../Config"

Item {
    id: root

    property StackView stackView: StackView.view
    property bool focusOnActivation: true
    property Item initialFocusItem: root
    property bool isTabBarHidden: false
    readonly property bool wide: GC.isDesktop() && width > 620

    Rectangle {
        anchors.fill: parent
        z: -1

        color: AmneziaStyle.color.bgBase
    }

    StackView.onActivated: {
        if (!root.focusOnActivation) {
            return
        }
        for (let item = root.Window.activeFocusItem; item; item = item.parent) {
            if (item === root.Overlay.overlay) {
                return
            }
        }
        root.initialFocusItem.forceActiveFocus()
    }
}
