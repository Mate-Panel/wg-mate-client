import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
import QtQuick.Layouts
import QtQuick.Shapes

import PageEnum 1.0
import Style 1.0
import AvailableLanguageEnum 1.0

import "./"
import "../Controls2"
import "../Config"

PageType {
    id: root

    property bool waiting: false
    readonly property real fit: Math.max(0, Math.min(1, (flickable.height - PageController.safeAreaTopMargin - PageController.safeAreaBottomMargin - 552) / 345))

    function sized(small, large) {
        return Math.round(small + (large - small) * root.fit)
    }

    function submit(link) {
        if (!PanelLoginController.isPanelLink(link)) {
            PageController.showErrorMessage(qsTr("This is not a subscription link"))
            return
        }
        root.waiting = true
        PanelLoginController.fetch(link)
    }

    Connections {
        target: ImportController

        function onPanelLinkScanned(link) {
            if (Qt.platform.os === "ios") {
                PageController.closePage()
            }
            linkField.text = link
            root.submit(link)
        }
    }

    Connections {
        target: PanelLoginController

        function onLinkOpened(link, isCurrentAccount) {
            linkField.text = link
        }

        function onAccountChanged() {
            if (root.waiting && PanelLoginController.hasAccount) {
                root.waiting = false
                PageController.goToPage(PageEnum.PageSetupWizardPanelLogin)
            }
        }

        function onErrorOccurred(message) {
            if (root.waiting) {
                root.waiting = false
                PageController.showErrorMessage(message)
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#0E0E11"
    }

    Shape {
        width: 420
        height: 420
        y: -140 + PageController.safeAreaTopMargin
        anchors.horizontalCenter: parent.horizontalCenter

        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: 210
                centerY: 210
                centerRadius: 210
                focalX: 210
                focalY: 210
                GradientStop { position: 0; color: "#38FB923C" }
                GradientStop { position: 1; color: "#00FB923C" }
            }
            PathAngleArc { centerX: 210; centerY: 210; radiusX: 210; radiusY: 210; startAngle: 0; sweepAngle: 360 }
        }
    }

    FlickableType {
        id: flickable

        anchors.top: parent.top

        contentHeight: Math.max(content.implicitHeight, flickable.height)

        ColumnLayout {
            id: content

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: flickable.contentHeight

            spacing: 0

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: PageController.safeAreaTopMargin + (backButton.visible ? 56 : root.sized(4, 56))

                IconButtonType {
                    id: backButton

                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.bottom: parent.bottom

                    visible: !PageController.isStartPageVisible() && root.stackView !== null && root.stackView.depth > 1
                    icon.source: "qrc:/images/controls/arrow-left.svg"
                    rotation: AmneziaStyle.isRightToLeft ? 180 : 0
                    Accessible.name: qsTr("Back")

                    onClicked: PageController.closePage()
                }
            }

            Rectangle {
                Layout.topMargin: root.sized(4, 16)
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: root.sized(60, 84)
                Layout.preferredHeight: Layout.preferredWidth

                radius: root.sized(17, 24)
                border.color: "#2A2A33"
                gradient: Gradient {
                    GradientStop { position: 0; color: "#2A2A33" }
                    GradientStop { position: 1; color: "#131318" }
                }

                Image {
                    anchors.centerIn: parent
                    width: root.sized(86, 120)
                    height: width
                    source: "qrc:/images/matelinkMark.svg"
                    sourceSize: Qt.size(120 * Screen.devicePixelRatio, 120 * Screen.devicePixelRatio)
                }
            }

            Text {
                Layout.topMargin: root.sized(6, 14)
                Layout.alignment: Qt.AlignHCenter

                visible: root.fit > 0.25
                text: Qt.application.name
                color: "#F4F4F5"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: root.sized(18, 22)
                font.weight: Font.ExtraBold
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: root.sized(14, 40)
                Layout.leftMargin: 24
                Layout.rightMargin: 24

                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: qsTr("Welcome to %1").arg(Qt.application.name)
                color: "#F4F4F5"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: root.sized(20, 24)
                font.weight: Font.ExtraBold
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: root.sized(2, 8)
                Layout.leftMargin: 24
                Layout.rightMargin: 24

                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                lineHeight: 1.2 + 0.3 * root.fit
                text: qsTr("Enter the subscription link you received from your provider and your servers will be added automatically.")
                color: "#A1A1AA"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: root.sized(13, 15)
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: root.sized(14, 36)
                Layout.leftMargin: 24
                Layout.rightMargin: 24

                horizontalAlignment: Text.AlignLeft
                text: qsTr("Subscription link")
                color: "#A1A1AA"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: root.sized(4, 8)
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                Layout.preferredHeight: root.sized(50, 56)

                radius: 16
                color: "#18181D"
                border.width: 1
                border.color: linkField.activeFocus ? "#FB923C" : "#2E2E37"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 6

                    spacing: 8

                    TextField {
                        id: linkField

                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        LayoutMirroring.enabled: false
                        horizontalAlignment: TextInput.AlignLeft
                        verticalAlignment: TextInput.AlignVCenter
                        inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
                        placeholderText: "https://panel.example.com/sub/…"
                        placeholderTextColor: "#6B6B75"
                        color: "#F4F4F5"
                        selectionColor: "#FB923C"
                        font.family: AmneziaStyle.fontFamily
                        font.pixelSize: 15
                        leftPadding: 0
                        rightPadding: 0
                        background: null

                        onAccepted: root.submit(text)
                    }

                    Button {
                        Layout.preferredHeight: root.sized(40, 44)

                        hoverEnabled: true
                        leftPadding: 14
                        rightPadding: 14

                        background: Rectangle {
                            radius: 12
                            color: parent.down ? "#30303A" : "#26262E"
                        }

                        contentItem: RowLayout {
                            spacing: 6

                            IconImage {
                                Layout.preferredWidth: 18
                                Layout.preferredHeight: 18
                                source: linkField.text === "" ? "qrc:/images/controls/copy.svg" : "qrc:/images/controls/close.svg"
                                sourceSize: Qt.size(18, 18)
                                color: "#F4F4F5"
                            }

                            Text {
                                visible: linkField.text === ""
                                text: qsTr("Paste")
                                color: "#F4F4F5"
                                font.family: AmneziaStyle.fontFamily
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                            }
                        }

                        Accessible.name: linkField.text === "" ? qsTr("Paste") : qsTr("Clear")

                        onClicked: {
                            if (linkField.text === "") {
                                linkField.paste()
                            } else {
                                linkField.clear()
                                linkField.forceActiveFocus()
                            }
                        }
                    }
                }
            }

            Button {
                id: continueButton

                Layout.fillWidth: true
                Layout.topMargin: root.sized(10, 16)
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                Layout.preferredHeight: root.sized(50, 56)

                enabled: linkField.text !== "" && !root.waiting

                background: Rectangle {
                    radius: 16
                    color: continueButton.down ? "#F97316" : "#FB923C"
                    opacity: continueButton.enabled || root.waiting ? 1 : 0.45
                }

                contentItem: Item {
                    RowLayout {
                        anchors.centerIn: parent
                        visible: !root.waiting
                        spacing: 8

                        Text {
                            text: qsTr("Continue")
                            color: "#1C0D02"
                            font.family: AmneziaStyle.fontFamily
                            font.pixelSize: 16
                            font.weight: Font.Bold
                        }

                        IconImage {
                            Layout.preferredWidth: 18
                            Layout.preferredHeight: 18
                            source: "qrc:/images/controls/arrow-right.svg"
                            sourceSize: Qt.size(18, 18)
                            rotation: AmneziaStyle.isRightToLeft ? 180 : 0
                            color: "#1C0D02"
                        }
                    }

                    SpinnerType {
                        anchors.centerIn: parent
                        visible: root.waiting
                        running: root.waiting
                        size: SpinnerType.Regular
                        color: "#1C0D02"
                    }
                }

                onClicked: root.submit(linkField.text)
            }

            Text {
                Layout.fillWidth: true
                Layout.topMargin: root.sized(8, 12)
                Layout.leftMargin: 24
                Layout.rightMargin: 24

                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                lineHeight: 1.2 + 0.2 * root.fit
                text: GC.isMobile() ? qsTr("When you continue, your phone model, Android version, app version and a device ID are sent to your provider.")
                                    : qsTr("When you continue, your system version, app version and a device ID are sent to your provider.")
                color: "#A1A1AA"
                font.family: AmneziaStyle.fontFamily
                font.pixelSize: 12
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: root.sized(8, 24)
                Layout.leftMargin: 24
                Layout.rightMargin: 24

                visible: SettingsController.isCameraPresent()
                spacing: 12

                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#26262E" }

                Text {
                    text: qsTr("or")
                    color: "#6B6B75"
                    font.family: AmneziaStyle.fontFamily
                    font.pixelSize: 13
                }

                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#26262E" }
            }

            Button {
                id: qrButton

                Layout.fillWidth: true
                Layout.topMargin: root.sized(8, 24)
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                Layout.preferredHeight: root.sized(48, 56)

                visible: SettingsController.isCameraPresent()
                enabled: !root.waiting

                background: Rectangle {
                    radius: 16
                    color: qrButton.down ? "#18181D" : "transparent"
                    border.width: 1
                    border.color: "#2E2E37"
                }

                contentItem: Item {
                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 10

                        IconImage {
                            Layout.preferredWidth: 20
                            Layout.preferredHeight: 20
                            source: "qrc:/images/controls/scan-line.svg"
                            sourceSize: Qt.size(20, 20)
                            color: "#FB923C"
                        }

                        Text {
                            text: qsTr("Scan QR code")
                            color: "#F4F4F5"
                            font.family: AmneziaStyle.fontFamily
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                        }
                    }
                }

                onClicked: {
                    ImportController.startDecodingQr()
                    if (Qt.platform.os === "ios") {
                        PageController.goToPage(PageEnum.PageSetupWizardQrReader)
                    }
                }
            }

            Item {
                Layout.fillHeight: true
                Layout.minimumHeight: root.sized(12, 32)
            }

            Button {
                id: languageButton

                Layout.alignment: Qt.AlignHCenter
                Layout.bottomMargin: root.sized(20, 48) + PageController.safeAreaBottomMargin
                Layout.preferredHeight: 36

                visible: PageController.isStartPageVisible()
                leftPadding: 14
                rightPadding: 14

                background: Rectangle {
                    radius: height / 2
                    color: "#18181D"
                    border.width: 1
                    border.color: "#26262E"
                }

                contentItem: RowLayout {
                    spacing: 6

                    IconImage {
                        Layout.preferredWidth: 16
                        Layout.preferredHeight: 16
                        source: "qrc:/images/controls/globe-2.svg"
                        sourceSize: Qt.size(16, 16)
                        color: "#A1A1AA"
                    }

                    Text {
                        text: AmneziaStyle.isRightToLeft ? "English" : "فارسی"
                        color: "#A1A1AA"
                        font.family: AmneziaStyle.isRightToLeft ? "PT Root UI VF" : "Vazirmatn"
                        font.pixelSize: 13
                    }
                }

                onClicked: Dialogs.languageChangeRequested(LanguageUiController.currentLanguageIndex === AvailableLanguageEnum.Persian
                                                           ? AvailableLanguageEnum.English
                                                           : AvailableLanguageEnum.Persian)
            }
        }
    }
}
