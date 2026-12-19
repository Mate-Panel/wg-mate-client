import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
import QtQuick.Shapes

import Style 1.0

import "../Controls2"

Button {
    id: root

    readonly property bool inProgress: ConnectionController.isConnectionInProgress || SmartConnectController.running || ProtocolController.waiting
    readonly property bool connected: ConnectionController.isConnected && !inProgress
    readonly property real coreSize: width * 156 / 192
    readonly property bool animating: connected && visible && Qt.application.state === Qt.ApplicationActive

    implicitWidth: 192
    implicitHeight: 192

    padding: 0
    hoverEnabled: true
    scale: root.down ? 0.96 : 1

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
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: AmneziaStyle.color.transparent
            border.width: 3
            border.color: "#26262E"
            opacity: root.inProgress ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: 250 }
            }
        }

        Shape {
            anchors.fill: parent
            visible: root.inProgress
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: AmneziaStyle.color.transparent
                strokeColor: "#FB923C"
                strokeWidth: 3
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: root.width / 2
                    centerY: root.height / 2
                    radiusX: root.width / 2 - 1.5
                    radiusY: root.height / 2 - 1.5
                    startAngle: -90
                    sweepAngle: 94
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

        Item {
            anchors.centerIn: parent
            width: root.width * 1.4
            height: width
            opacity: root.connected ? 1 : 0

            Behavior on opacity {
                NumberAnimation { duration: 400 }
            }

            Repeater {
                model: 3

                Rectangle {
                    id: wave

                    anchors.fill: parent
                    radius: width / 2
                    color: AmneziaStyle.color.transparent
                    border.width: 2.5
                    border.color: "#FB923C"
                    opacity: 0

                    SequentialAnimation {
                        running: root.animating
                        onStopped: wave.opacity = 0

                        PauseAnimation { duration: index * 1200 }

                        ParallelAnimation {
                            loops: Animation.Infinite

                            NumberAnimation { target: wave; property: "scale"; from: 0.58; to: 1; duration: 3600 }
                            NumberAnimation { target: wave; property: "opacity"; from: 0.5; to: 0; duration: 3600 }
                        }
                    }
                }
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
            color: root.connected ? "#FB923C" : "#26262E"

            Behavior on color {
                ColorAnimation { duration: 250 }
            }
        }

        IconImage {
            anchors.centerIn: parent
            width: Math.min(54, root.width * 0.34)
            height: width
            source: "qrc:/images/controls/power.svg"
            sourceSize: Qt.size(54, 54)
            color: root.connected ? "#1C0D02" : root.inProgress ? "#FDBA74" : "#F4F4F5"
        }
    }

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }

    onClicked: {
        if (SmartConnectController.running) {
            SmartConnectController.cancel()
        } else if (ProtocolController.waiting) {
            ProtocolController.cancel()
        } else {
            ConnectionController.connectButtonClicked()
        }
    }

    Keys.onEnterPressed: root.clicked()
    Keys.onReturnPressed: root.clicked()
}
