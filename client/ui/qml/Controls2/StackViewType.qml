import QtQuick
import QtQuick.Controls.Basic

import Style 1.0

StackView {
    id: root

    readonly property real slideDirection: AmneziaStyle.isRightToLeft ? -1 : 1

    pushEnter: Transition {
        ParallelAnimation {
            NumberAnimation {
                property: "x"
                from: root.width * 0.3 * root.slideDirection
                to: 0
                duration: 260
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                property: "opacity"
                from: 0
                to: 1
                duration: 260
                easing.type: Easing.OutCubic
            }
        }
    }

    pushExit: Transition {
        ParallelAnimation {
            NumberAnimation {
                property: "x"
                from: 0
                to: -root.width * 0.15 * root.slideDirection
                duration: 260
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                property: "opacity"
                from: 1
                to: 0
                duration: 200
            }
        }
    }

    popEnter: Transition {
        ParallelAnimation {
            NumberAnimation {
                property: "x"
                from: -root.width * 0.15 * root.slideDirection
                to: 0
                duration: 260
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                property: "opacity"
                from: 0
                to: 1
                duration: 260
                easing.type: Easing.OutCubic
            }
        }
    }

    popExit: Transition {
        ParallelAnimation {
            NumberAnimation {
                property: "x"
                from: 0
                to: root.width * 0.3 * root.slideDirection
                duration: 260
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                property: "opacity"
                from: 1
                to: 0
                duration: 200
            }
        }
    }

    replaceEnter: Transition {
        PropertyAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: 200
        }
    }

    replaceExit: Transition {
        PropertyAnimation {
            property: "opacity"
            from: 1
            to: 0
            duration: 200
        }
    }
}
