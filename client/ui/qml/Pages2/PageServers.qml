import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import SortFilterProxyModel 0.2

import PageEnum 1.0
import ContainerProps 1.0
import ContainersModelFilters 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Controls2/TextTypes"
import "../Config"
import "../Components"

PageType {
    id: root

    Connections {
        target: PageController

        function onRestorePageHomeState(isContainerInstalled) {
            if (isContainerInstalled) {
                containersSheet.open()
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent

        spacing: 0

        NavigationBarType {
            Layout.fillWidth: true

            title: qsTr("Servers")
        }

        HomeServerSummary {
            Layout.fillWidth: true

            expanded: true
            outdatedWarningVisible: ServersUiController.defaultServerHasOutdatedAwgContainer
        }

        ButtonType {
            id: containersDropDown

            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: parent.width - 32
            Layout.topMargin: 16

            text: ServersUiController.defaultServerDefaultContainerName
            rightImageSource: "qrc:/images/controls/chevron-down.svg"

            onClicked: containersSheet.open()
        }

        ServersListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 24
        }
    }

    SheetType {
        id: containersSheet

        expandedHeight: windowHeight * 0.9

        ColumnLayout {
            anchors.fill: parent

            spacing: 0

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 48

                IconButtonType {
                    anchors.left: parent.left
                    anchors.leftMargin: 4
                    icon.source: "qrc:/images/controls/arrow-left.svg"
                    Accessible.name: qsTr("Back")

                    onClicked: containersSheet.close()
                }
            }

            SectionHeaderType {
                Layout.fillWidth: true
                Layout.topMargin: 16
                Layout.leftMargin: 16
                Layout.rightMargin: 16
                Layout.bottomMargin: 32

                headerText: qsTr("VPN protocol")
                descriptionText: qsTr("Select an installed protocol or add a new one")
            }

            HomeContainersListView {
                id: containersListView

                Layout.fillWidth: true
                Layout.fillHeight: true

                bottomMargin: 16 + PageController.safeAreaBottomMargin

                onActivated: containersSheet.close()

                Connections {
                    target: ServersUiController

                    function onDefaultServerIdChanged() {
                        containersListView.updateContainersModelFilters()
                    }
                }

                function updateContainersModelFilters() {
                    if (ServersUiController.isServerHasWriteAccess(ServersUiController.defaultServerId)) {
                        proxyDefaultServerContainersModel.filters = ContainersModelFilters.getWriteAccessProtocolsListFilters()
                    } else {
                        proxyDefaultServerContainersModel.filters = ContainersModelFilters.getReadAccessProtocolsListFilters()
                    }
                }

                model: SortFilterProxyModel {
                    id: proxyDefaultServerContainersModel
                    sourceModel: DefaultServerContainersModel

                    sorters: [
                        RoleSorter { roleName: "isInstalled"; sortOrder: Qt.DescendingOrder }
                    ]
                }

                Component.onCompleted: updateContainersModelFilters()
            }
        }
    }
}
