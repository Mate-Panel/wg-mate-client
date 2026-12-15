import QtQuick

import Style 1.0

Row {
    id: root

    property string text
    property color color: "#F4F4F5"
    property int pixelSize: 15
    property int weight: Font.Bold
    readonly property string digits: AmneziaStyle.isRightToLeft ? "۰۱۲۳۴۵۶۷۸۹" : "0123456789"

    LayoutMirroring.enabled: false
    layoutDirection: Qt.RightToLeft

    Accessible.role: Accessible.StaticText
    Accessible.name: root.text

    Text {
        id: sample

        visible: false
        text: root.digits.charAt(0)
        font.family: AmneziaStyle.fontFamily
        font.pixelSize: root.pixelSize
        font.weight: root.weight
    }

    Repeater {
        model: root.text.length

        Item {
            id: cell

            readonly property string character: root.text.charAt(root.text.length - 1 - index)
            readonly property int digit: root.digits.indexOf(character)

            width: cell.digit < 0 ? plain.implicitWidth : sample.implicitWidth
            height: sample.implicitHeight
            clip: true

            Text {
                id: plain

                visible: cell.digit < 0
                text: cell.character
                color: root.color
                font: sample.font
            }

            Column {
                visible: cell.digit >= 0
                y: -Math.max(0, cell.digit) * sample.implicitHeight

                Behavior on y {
                    NumberAnimation { duration: 600; easing.type: Easing.OutCubic }
                }

                Repeater {
                    model: 10

                    Text {
                        width: sample.implicitWidth
                        height: sample.implicitHeight
                        horizontalAlignment: Text.AlignHCenter
                        text: root.digits.charAt(index)
                        color: root.color
                        font: sample.font
                    }
                }
            }
        }
    }
}
