import QtQuick
import QtQuick.Controls
import QtQuick.Controls.impl
import QtQuick.Shapes

import Style 1.0

import "../Controls2"

Button {
    id: root

    readonly property bool inProgress: ConnectionController.isConnectionInProgress
    readonly property bool connected: ConnectionController.isConnected && !inProgress
    readonly property real coreSize: width * 160 / 208

    implicitWidth: 208
    implicitHeight: 208

    padding: 0
    hoverEnabled: true
    scale: root.down ? 0.97 : 1

    Accessible.name: root.inProgress ? qsTr("Cancel") : root.connected ? qsTr("Disconnect") : qsTr("Connect")

    Behavior on scale {
        NumberAnimation { duration: 120 }
    }

    Connections {
        target: ConnectionController

        function onPreparingConfig() {
            PageController.showNotificationMessage(qsTr("Unable to disconnect during configuration preparation"))
        }
    }

    background: Item {
        Shape {
            id: halo

            readonly property real haloRadius: root.width * 0.64

            anchors.centerIn: parent
            width: haloRadius * 2
            height: haloRadius * 2
            opacity: root.connected ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: 300 }
            }

            ShapePath {
                strokeWidth: -1
                fillGradient: RadialGradient {
                    centerX: halo.haloRadius
                    centerY: halo.haloRadius
                    centerRadius: halo.haloRadius
                    focalX: halo.haloRadius
                    focalY: halo.haloRadius
                    GradientStop { position: 0.55; color: "#80FB923C" }
                    GradientStop { position: 1; color: "#00FB923C" }
                }
                PathAngleArc {
                    centerX: halo.haloRadius
                    centerY: halo.haloRadius
                    radiusX: halo.haloRadius
                    radiusY: halo.haloRadius
                    startAngle: 0
                    sweepAngle: 360
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: root.connected ? "#1FFB923C" : "#131318"
            border.width: root.inProgress ? 4 : 1
            border.color: root.connected ? "#66FB923C" : root.inProgress ? "#26262E" : "#23232B"
        }

        Shape {
            anchors.fill: parent
            visible: root.inProgress
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: AmneziaStyle.color.transparent
                strokeColor: "#FB923C"
                strokeWidth: 4
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: root.width / 2
                    centerY: root.height / 2
                    radiusX: root.width / 2 - 2
                    radiusY: root.height / 2 - 2
                    startAngle: -90
                    sweepAngle: 108
                }
            }

            RotationAnimator on rotation {
                running: root.inProgress
                from: 0
                to: 360
                loops: Animation.Infinite
                duration: 1100
            }
        }

        FocusRingType {
            radius: root.width / 2
            accent: true
            visible: root.visualFocus
        }
    }

    contentItem: Item {
        Rectangle {
            anchors.centerIn: parent
            width: root.coreSize
            height: root.coreSize
            radius: width / 2
            border.width: 1
            border.color: root.inProgress ? "#4A3420" : "#34343E"
            gradient: Gradient {
                GradientStop { position: 0; color: root.inProgress ? "#33261B" : "#2A2A33" }
                GradientStop { position: 1; color: root.inProgress ? "#1C1712" : "#18181D" }
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: root.coreSize
            height: root.coreSize
            radius: width / 2
            opacity: root.connected ? 1 : 0
            gradient: Gradient {
                GradientStop { position: 0; color: "#FDBA74" }
                GradientStop { position: 0.45; color: "#FB923C" }
                GradientStop { position: 1; color: "#E8590C" }
            }

            Behavior on opacity {
                NumberAnimation { duration: 300 }
            }
        }

        IconImage {
            anchors.centerIn: parent
            width: root.coreSize * 0.375
            height: width
            source: "qrc:/images/controls/power.svg"
            sourceSize: Qt.size(60, 60)
            color: root.connected ? "#1C0D02" : root.inProgress ? "#FDBA74" : "#F4F4F5"
        }
    }

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }

    onClicked: ConnectionController.connectButtonClicked()

    Keys.onEnterPressed: root.clicked()
    Keys.onReturnPressed: root.clicked()
}
