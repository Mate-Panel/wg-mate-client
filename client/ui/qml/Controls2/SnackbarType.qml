import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
import QtQuick.Layouts

import Style 1.0

import "TextTypes"

Popup {
    id: root

    property string text
    property string actionText
    property bool closable: false
    property int duration: 4000
    property real bottomOffset: PageController.safeAreaBottomMargin

    signal actionTriggered()

    function show(message, action) {
        root.text = message
        root.actionText = action || ""
        swipe.offsetX = 0
        swipe.offsetY = 0
        root.open()
        if (root.duration > 0) {
            hideTimer.restart()
        }
    }

    parent: Overlay.overlay

    z: 1

    width: Math.min(parent.width - 40, 520)
    x: Math.round((parent.width - width) / 2)
    y: parent.height - height - 16 - root.bottomOffset - PageController.imeHeight

    leftPadding: 12
    rightPadding: actionButton.visible ? 8 : 16
    topPadding: 10
    bottomPadding: 10

    modal: false
    focus: root.closable
    closePolicy: root.closable ? Popup.CloseOnEscape : Popup.NoAutoClose

    onOpened: {
        if (root.closable) {
            actionButton.forceActiveFocus()
        }
    }

    onClosed: hideTimer.stop()

    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200 }
        NumberAnimation { target: swipe; property: "offsetY"; from: 32; to: 0; duration: 260; easing.type: Easing.OutCubic }
    }

    exit: Transition {
        NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 150 }
    }

    background: Item {
        transform: Translate {
            x: swipe.offsetX
            y: swipe.offsetY
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -1
            anchors.topMargin: 3
            anchors.bottomMargin: -5
            radius: 20
            color: "#80000000"
        }

        Rectangle {
            anchors.fill: parent
            radius: 18
            color: "#222229"
            border.color: root.closable ? "#5C2B2E" : "#3A3A44"
        }
    }

    contentItem: Item {
        id: swipe

        property real offsetX: 0
        property real offsetY: 0

        implicitHeight: Math.max(content.implicitHeight, actionButton.visible ? 40 : 0)

        transform: Translate {
            x: swipe.offsetX
            y: swipe.offsetY
        }

        TapHandler {
            enabled: !root.closable
            onTapped: root.close()
        }

        DragHandler {
            id: swipeHandler

            target: null

            onActiveTranslationChanged: {
                swipe.offsetX = swipeHandler.activeTranslation.x
                swipe.offsetY = Math.max(0, swipeHandler.activeTranslation.y)
            }

            onActiveChanged: {
                if (swipeHandler.active) {
                    hideTimer.stop()
                    return
                }
                if (Math.abs(swipe.offsetX) > 60 || swipe.offsetY > 40) {
                    root.close()
                    return
                }
                swipe.offsetX = 0
                swipe.offsetY = 0
                if (root.duration > 0) {
                    hideTimer.restart()
                }
            }
        }

        RowLayout {
            id: content

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter

            spacing: 12

            Rectangle {
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                Layout.alignment: Qt.AlignVCenter
                radius: 11
                color: root.closable ? "#29F87171" : "#29FB923C"

                IconImage {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    source: root.closable ? "qrc:/images/controls/x-circle.svg" : "qrc:/images/controls/info.svg"
                    sourceSize: Qt.size(20, 20)
                    color: root.closable ? "#F87171" : "#FB923C"
                }
            }

            SmallTextType {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter

                text: root.text.replace(/\n/g, "<br>")
                textFormat: Text.RichText
                color: "#F4F4F5"
            }

            AbstractButton {
                id: actionButton

                Layout.alignment: Qt.AlignVCenter
                Layout.maximumWidth: content.width / 2

                visible: root.actionText !== "" || root.closable

                implicitWidth: actionLabel.implicitWidth + 28
                implicitHeight: 40

                hoverEnabled: true

                text: root.actionText !== "" ? root.actionText : qsTr("Close")

                background: Rectangle {
                    radius: 12
                    color: actionButton.down ? "#3A3A44" : actionButton.hovered ? "#2E2E37" : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: 150 }
                    }

                    FocusRingType {
                        radius: 16
                        visible: actionButton.visualFocus
                    }
                }

                contentItem: BodyTextType {
                    id: actionLabel

                    text: actionButton.text
                    color: "#FDBA74"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    wrapMode: Text.NoWrap
                    elide: Text.ElideRight
                }

                HoverHandler {
                    cursorShape: Qt.PointingHandCursor
                }

                onClicked: {
                    const hasAction = root.actionText !== ""
                    root.close()
                    if (hasAction) {
                        root.actionTriggered()
                    }
                }

                Keys.onEnterPressed: actionButton.clicked()
                Keys.onReturnPressed: actionButton.clicked()
            }
        }
    }

    Timer {
        id: hideTimer

        interval: root.duration
        repeat: false
        onTriggered: root.close()
    }
}
