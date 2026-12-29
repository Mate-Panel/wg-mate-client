import QtQuick

import Style 1.0

Rectangle {
    id: root

    property string protocol

    readonly property string key: protocol.toLowerCase()

    implicitWidth: 36
    implicitHeight: 36

    radius: width * 0.28
    color: key.startsWith("openvpn") ? "#2E2418" : key.startsWith("amneziawg") ? "#2A1F33" : key.startsWith("l2tp") ? "#1F3329" : "#1F2A3A"

    Text {
        anchors.centerIn: parent
        text: root.key.startsWith("openvpn") ? "OVPN" : root.key.startsWith("amneziawg") ? "AWG" : root.key.startsWith("l2tp") ? "L2TP" : "WG"
        color: root.key.startsWith("openvpn") ? "#FDBA74" : root.key.startsWith("amneziawg") ? "#D8B4FE" : root.key.startsWith("l2tp") ? "#86EFAC" : "#93C5FD"
        font.family: AmneziaStyle.fontFamily
        font.pixelSize: 11
        font.weight: Font.ExtraBold
    }
}
