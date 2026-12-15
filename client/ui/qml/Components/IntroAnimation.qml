import QtQuick
import QtQuick.Shapes

import Style 1.0

Rectangle {
    id: root

    signal finished()

    readonly property real unit: logo.width / 1024

    color: "#0E0E11"

    MouseArea {
        anchors.fill: parent
        onClicked: timeline.complete()
    }

    Item {
        id: logo

        anchors.centerIn: parent
        anchors.verticalCenterOffset: -24
        width: 230
        height: 230

        Rectangle {
            id: ripple

            x: 512 * root.unit - width / 2
            y: 548 * root.unit - height / 2
            width: 60
            height: 60
            radius: 30
            color: "#FB923C"
            opacity: 0
        }

        Shape {
            id: drawing

            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: "transparent"
                strokeColor: "#FB923C"
                strokeWidth: 92 * root.unit
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                trim.end: stroke.progress

                PathMove { x: 318 * root.unit; y: 712 * root.unit }
                PathLine { x: 318 * root.unit; y: 340 * root.unit }
                PathLine { x: 512 * root.unit; y: 548 * root.unit }
                PathLine { x: 706 * root.unit; y: 340 * root.unit }
                PathLine { x: 706 * root.unit; y: 712 * root.unit }
            }
        }

        Image {
            id: mark

            anchors.fill: parent
            source: "qrc:/images/matelinkMark.svg"
            sourceSize: Qt.size(width, height)
            opacity: 0
        }
    }

    Text {
        id: name

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: logo.bottom
        anchors.topMargin: -20
        text: Qt.application.name
        color: "#F4F4F5"
        opacity: 0
        font.family: AmneziaStyle.fontFamily
        font.pixelSize: 26
        font.weight: Font.ExtraBold

        transform: Translate { id: nameShift; y: 14 }
    }

    QtObject {
        id: stroke

        property real progress: 0.001
    }

    Timer {
        interval: 120
        running: true
        onTriggered: timeline.start()
    }

    SequentialAnimation {
        id: timeline

        NumberAnimation { target: stroke; property: "progress"; to: 1; duration: 700; easing.type: Easing.InOutCubic }

        ParallelAnimation {
            NumberAnimation { target: mark; property: "opacity"; to: 1; duration: 260 }
            NumberAnimation { target: ripple; property: "scale"; from: 0.6; to: 6; duration: 700; easing.type: Easing.OutCubic }
            NumberAnimation { target: ripple; property: "opacity"; from: 0.35; to: 0; duration: 700; easing.type: Easing.OutCubic }
            NumberAnimation { target: name; property: "opacity"; to: 1; duration: 350 }
            NumberAnimation { target: nameShift; property: "y"; to: 0; duration: 450; easing.type: Easing.OutCubic }
            SequentialAnimation {
                NumberAnimation { target: logo; property: "scale"; to: 1.07; duration: 160; easing.type: Easing.OutQuad }
                NumberAnimation { target: logo; property: "scale"; to: 1; duration: 300; easing.type: Easing.OutBack }
            }
        }

        PauseAnimation { duration: 200 }

        NumberAnimation { target: root; property: "opacity"; to: 0; duration: 320; easing.type: Easing.OutCubic }

        ScriptAction { script: root.finished() }
    }
}
