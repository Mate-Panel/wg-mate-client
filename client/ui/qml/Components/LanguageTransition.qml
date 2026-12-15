import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Shapes

import AvailableLanguageEnum 1.0
import Style 1.0

Rectangle {
    id: root

    property int language: AvailableLanguageEnum.Persian

    function start(newLanguage) {
        if (timeline.running) {
            return
        }
        root.language = newLanguage
        timeline.start()
    }

    parent: Overlay.overlay
    anchors.fill: parent
    z: 1000

    color: AmneziaStyle.color.bgBase
    opacity: 0
    visible: opacity > 0

    MouseArea {
        anchors.fill: parent
    }

    Item {
        id: badge

        anchors.centerIn: parent
        anchors.verticalCenterOffset: -24
        width: 112
        height: 112

        Image {
            anchors.centerIn: parent
            width: 104
            height: 104
            source: "qrc:/images/matelinkMark.svg"
            sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: "transparent"
                strokeColor: "#26262E"
                strokeWidth: 3

                PathAngleArc { centerX: 56; centerY: 56; radiusX: 54; radiusY: 54; startAngle: 0; sweepAngle: 360 }
            }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: "transparent"
                strokeColor: "#FB923C"
                strokeWidth: 3
                capStyle: ShapePath.RoundCap

                PathAngleArc { centerX: 56; centerY: 56; radiusX: 54; radiusY: 54; startAngle: -90; sweepAngle: 100 }
            }

            RotationAnimator on rotation {
                from: 0
                to: 360
                duration: 900
                loops: Animation.Infinite
                running: root.visible
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: badge.bottom
        anchors.topMargin: 24

        text: root.language === AvailableLanguageEnum.Persian ? "در حال تغییر زبان…" : "Changing language…"
        color: "#A1A1AA"
        font.family: "Vazirmatn"
        font.pixelSize: 15
    }

    SequentialAnimation {
        id: timeline

        ParallelAnimation {
            NumberAnimation { target: root; property: "opacity"; to: 1; duration: 220; easing.type: Easing.OutCubic }
            NumberAnimation { target: badge; property: "scale"; from: 0.85; to: 1; duration: 320; easing.type: Easing.OutBack }
        }

        ScriptAction { script: LanguageUiController.changeLanguage(root.language) }

        PauseAnimation { duration: 600 }

        ParallelAnimation {
            NumberAnimation { target: root; property: "opacity"; to: 0; duration: 320; easing.type: Easing.InOutCubic }
            NumberAnimation { target: badge; property: "scale"; to: 1.08; duration: 320; easing.type: Easing.InOutCubic }
        }
    }
}
