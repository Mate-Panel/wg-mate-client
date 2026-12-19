import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl
import QtQuick.Layouts

import PageEnum 1.0
import Style 1.0

import "./"
import "../Controls2"
import "../Controls2/TextTypes"
import "../Config"
import "../Components"

PageType {
    id: root

    property bool isControlsDisabled: false
    property bool isTabBarDisabled: false
    property bool isTabBarShown: true
    readonly property real tabBarHeight: tabBar.visible ? tabBar.height : 0
    readonly property bool wideWindow: GC.isDesktop() && width >= 900

    function openSection(page) {
        const tabIndex = [PageEnum.PageHome, PageEnum.PageServers, PageEnum.PageTools].indexOf(page)
        if (tabIndex >= 0) {
            tabBar.setCurrentIndex(tabIndex)
            tabBarStackView.goToTabBarPage(page)
            if (page === PageEnum.PageHome) {
                ServersUiController.setProcessedServerId(ServersUiController.defaultServerId)
            }
            return
        }
        tabBarStackView.pop(null, StackView.Immediate)
        PageController.goToPage(page)
    }

    Connections {
        target: PageController

        function onGoToPageHome() {
            if (PageController.isStartPageVisible()) {
                root.isTabBarShown = false
                tabBarStackView.goToTabBarPage(PageEnum.PageSetupWizardConfigSource)
            } else {
                root.isTabBarShown = true
                tabBar.setCurrentIndex(0)
                tabBarStackView.goToTabBarPage(PageEnum.PageHome)
            }
        }

        function onDisableControls(disabled) {
            isControlsDisabled = disabled
        }

        function onDisableTabBar(disabled) {
            isTabBarDisabled = disabled
        }

        function onClosePage() {
            if (tabBarStackView.depth <= 1) {
                PageController.hideWindow()
                return
            }
            tabBarStackView.pop(root.wideWindow ? StackView.Immediate : StackView.PopTransition)
        }

        function onGoToPage(page, slide, pageProperties) {
            var pagePath = PageController.getPagePath(page)
            var properties = Object.assign({ "objectName" : pagePath }, pageProperties)

            if (slide && !root.wideWindow) {
                tabBarStackView.push(pagePath, properties, StackView.PushTransition)
            } else {
                tabBarStackView.push(pagePath, properties, StackView.Immediate)
            }
        }

        function onGoToStartPage() {
            while (tabBarStackView.depth > 1) {
                tabBarStackView.pop()
            }
        }

        function onEscapePressed() {
            if (root.isControlsDisabled || root.isTabBarDisabled) {
                return
            }

            PageController.closePage()
        }
    }

    Connections {
        target: ImportController

        function onImportErrorOccurred(error, goToPageHome) {
            PageController.showErrorMessage(error)
        }

        function onRestoreAppConfig(data) {
            PageController.showBusyIndicator(true)
            SettingsController.restoreAppConfigFromData(data)
            PageController.showBusyIndicator(false)
        }
    }

    Connections {
        target: SettingsController

        function onLoggingDisableByWatcher() {
            PageController.showNotificationMessage(qsTr("Logging was disabled after 14 days, log files were deleted"))
        }

        function onRestoreBackupFinished() {
            PageController.showNotificationMessage(qsTr("Settings restored from backup file"))
            PageController.goToPageHome()
        }

        function onLoggingStateChanged() {
            if (SettingsController.isLoggingEnabled) {
                var message = qsTr("Logging is enabled. Note that logs will be automatically " +
                                   "disabled after 14 days, and all log files will be deleted.")
                PageController.showNotificationMessage(message)
            }
        }
    }

    Rectangle {
        id: pane

        anchors.top: parent.top
        anchors.right: parent.right
        anchors.left: sideBar.visible ? sideBar.right : parent.left
        anchors.bottom: tabBar.top

        color: "#0E0E11"
    }

    SideBar {
        id: sideBar

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.bottom: parent.bottom

        visible: root.wideWindow && root.isTabBarShown
        enabled: !root.isControlsDisabled && !root.isTabBarDisabled

        currentPagePath: {
            const opened = tabBarStackView.depth > 1 && tabBarStackView.currentItem ? tabBarStackView.get(1, StackView.DontLoad) : null
            const sections = [PageEnum.PageSettings, PageEnum.PageSettingsAbout, PageEnum.PageSettingsUpdate, PageEnum.PageSettingsAccount]
            if (opened && sections.some(page => PageController.getPagePath(page) === opened.objectName)) {
                return opened.objectName
            }
            return tabBarStackView.currentItem ? tabBarStackView.get(0, StackView.DontLoad)?.objectName ?? "" : ""
        }

        onPageRequested: page => root.openSection(page)
        onLogoutRequested: logoutSheet.open()
    }

    StackViewType {
        id: tabBarStackView

        readonly property bool homeShown: currentItem !== null && currentItem.objectName === PageController.getPagePath(PageEnum.PageHome)
        readonly property real widestContent: !GC.isDesktop() ? pane.width : !root.wideWindow ? 600 : !root.isTabBarShown ? 480 : homeShown ? 1100 : 760

        anchors.top: pane.top
        anchors.bottom: pane.bottom
        anchors.horizontalCenter: pane.horizontalCenter
        width: Math.min(pane.width, widestContent)

        enabled: !root.isControlsDisabled

        function goToTabBarPage(page) {
            var pagePath = PageController.getPagePath(page)
            tabBarStackView.clear(StackView.Immediate)
            tabBarStackView.replace(pagePath, { "objectName" : pagePath }, StackView.Immediate)
        }

        Component.onCompleted: {
            var pagePath
            if (PageController.isStartPageVisible()) {
                root.isTabBarShown = false
                pagePath = PageController.getPagePath(PageEnum.PageSetupWizardConfigSource)
            } else {
                root.isTabBarShown = true
                pagePath = PageController.getPagePath(PageEnum.PageHome)
                ServersUiController.setProcessedServerId(ServersUiController.defaultServerId)
            }

            tabBarStackView.push(pagePath, { "objectName" : pagePath })
        }
    }

    TabBarType {
        id: tabBar

        anchors.right: parent.right
        anchors.left: parent.left
        anchors.bottom: parent.bottom

        visible: root.isTabBarShown && !root.wideWindow
                 && tabBarStackView.depth <= 1
                 && !(tabBarStackView.currentItem && tabBarStackView.currentItem.isTabBarHidden === true)

        // Also adjust TabBar position when keyboard appears (Android 14+ workaround)
        anchors.bottomMargin: PageController.imeHeight

        height: visible ? implicitHeight : 0

        enabled: !root.isControlsDisabled && !root.isTabBarDisabled

        TabBarButtonType {
            id: homeTabButton

            text: qsTr("Home")
            icon.source: "qrc:/images/controls/home.svg"

            onClicked: {
                tabBarStackView.goToTabBarPage(PageEnum.PageHome)
                ServersUiController.setProcessedServerId(ServersUiController.defaultServerId)
            }
        }

        TabBarButtonType {
            id: serversTabButton

            text: qsTr("Servers")
            icon.source: "qrc:/images/controls/server.svg"

            onClicked: {
                tabBarStackView.goToTabBarPage(PageEnum.PageServers)
            }
        }

        TabBarButtonType {
            text: qsTr("Tools")
            icon.source: "qrc:/images/controls/grid.svg"

            onClicked: tabBarStackView.goToTabBarPage(PageEnum.PageTools)
        }
    }

    Connections {
        target: PanelLoginController

        function onLinkOpened(link, isCurrentAccount) {
            if (PageController.isStartPageVisible()) {
                PageController.goToStartPage()
            } else {
                PageController.showNotificationMessage(isCurrentAccount ? qsTr("You are already signed in with this account")
                                                                        : qsTr("To use another account, sign out first"))
            }
        }
    }

    Connections {
        target: UpdateNoticeController

        function onVersionChanged() {
            if (UpdateNoticeController.version === "") {
                return
            }
            PageController.showNotificationMessage(qsTr("Version %1 is available. Open the menu to download it.").arg(UpdateNoticeController.version))
        }
    }

    Connections {
        target: ProtocolController

        function onNothingConnected() {
            PageController.showErrorMessage(PanelLoginController.endedText(ServersUiController.defaultServerId)
                                            || qsTr("None of the connection methods worked. Try another server or check your internet connection."))
        }
    }

    Connections {
        target: SmartConnectController

        function onBestFound(serverName, latencyMsecs) {
            PageController.showNotificationMessage(latencyMsecs > 0 ? qsTr("Best server: %1 (%2 ms)").arg(serverName).arg(latencyMsecs)
                                                                    : qsTr("Best server: %1").arg(serverName))
        }

        function onNothingFound() {
            PageController.showErrorMessage(qsTr("None of the servers responded. Check your internet connection."))
        }
    }

    Connections {
        target: tabBarStackView.currentItem
        ignoreUnknownSignals: true

        function onServersTabRequested() {
            tabBar.setCurrentIndex(1)
            tabBarStackView.goToTabBarPage(PageEnum.PageServers)
        }
    }

    Button {
        id: menuButton

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: PageController.safeAreaTopMargin + 12
        anchors.leftMargin: 20
        width: 44
        height: 44

        visible: tabBar.visible

        background: Rectangle {
            radius: 14
            color: menuButton.down ? "#22222A" : "#18181D"
        }

        contentItem: Item {
            IconImage {
                anchors.centerIn: parent
                width: 20
                height: 20
                source: "qrc:/images/controls/menu.svg"
                sourceSize: Qt.size(20, 20)
                mirror: AmneziaStyle.isRightToLeft
                color: "#F4F4F5"
            }

            DotBadgeType {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 8
                visible: UpdateNoticeController.version !== ""
                color: "#FB923C"
            }
        }

        Accessible.name: qsTr("Settings")

        onClicked: sideMenu.open()
    }

    SideMenu {
        id: sideMenu

        onLogoutRequested: logoutSheet.open()
    }

    LogoutSheet {
        id: logoutSheet

        parent: root
    }
}
