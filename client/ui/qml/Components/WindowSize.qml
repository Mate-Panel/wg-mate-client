import QtCore
import QtQuick
import QtQuick.Window

Item {
    id: root

    required property Window window

    function remember() {
        if (root.window.visibility === Window.Windowed) {
            saved.width = root.window.width
            saved.height = root.window.height
        }
    }

    function show() {
        if (saved.maximized) {
            root.window.showMaximized()
        } else {
            root.window.show()
        }
    }

    Settings {
        id: saved

        property int width: 1040
        property int height: 700
        property bool maximized: false

        location: StandardPaths.writableLocation(StandardPaths.AppConfigLocation) + "/window.ini"
        category: "window"
    }

    Connections {
        target: root.window

        function onWidthChanged() {
            root.remember()
        }

        function onHeightChanged() {
            root.remember()
        }

        function onVisibilityChanged() {
            if (root.window.visibility === Window.Maximized || root.window.visibility === Window.Windowed) {
                saved.maximized = root.window.visibility === Window.Maximized
            }
        }
    }

    Component.onCompleted: {
        root.window.width = Math.max(root.window.minimumWidth, Math.min(saved.width, Screen.desktopAvailableWidth - 40))
        root.window.height = Math.max(root.window.minimumHeight, Math.min(saved.height, Screen.desktopAvailableHeight - 60))
    }
}
