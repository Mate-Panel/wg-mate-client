#ifndef PAGE_ENUM_H
#define PAGE_ENUM_H

#include <QObject>
#include <QQmlEngine>

namespace PageLoader
{
    Q_NAMESPACE
    enum class PageEnum {
        PageStart = 0,
        PageHome,
        PageServers,
        PageTools,
        PageToolsLanSharing,

        PageSettingsServerInfo,
        PageSettings,
        PageSettingsDns,
        PageSettingsAbout,
        PageSettingsAccount,
        PageSettingsLogging,
        PageSettingsLogViewer,
        PageSettingsSplitTunneling,
        PageSettingsAppSplitTunneling,
        PageSettingsKillSwitch,
        PageSettingsKillSwitchExceptions,
        PageSettingsKillSwitchAndroid,
        PageSettingsUpdate,

        PageSetupWizardConfigSource,
        PageSetupWizardPanelLogin,
        PageSetupWizardQrReader,
    };
    Q_ENUM_NS(PageEnum)

    static void declareQmlPageEnum()
    {
        qmlRegisterUncreatableMetaObject(PageLoader::staticMetaObject, "PageEnum", 1, 0, "PageEnum", "Error: only enums");
    }
}

#endif // PAGE_ENUM_H
