#include "toolsUiController.h"

#ifdef Q_OS_ANDROID
    #include "platforms/android/android_controller.h"
#endif

namespace
{
    constexpr int proxyPort = 8899;
}

ToolsUiController::ToolsUiController(QObject *parent) : QObject(parent)
{
}

bool ToolsUiController::lanSharing() const
{
    return m_lanSharing;
}

void ToolsUiController::setLanSharing(bool enabled)
{
    m_lanSharing = enabled;
#ifdef Q_OS_ANDROID
    AndroidController::instance()->setLanSharingEnabled(enabled);
#endif
    emit changed();
}

QStringList ToolsUiController::lanAddresses() const
{
    return m_lanAddresses;
}

int ToolsUiController::lanPort() const
{
    return proxyPort;
}

void ToolsUiController::refresh()
{
#ifdef Q_OS_ANDROID
    auto *android = AndroidController::instance();
    m_lanSharing = android->isLanSharingEnabled();
    m_lanAddresses = android->getLanAddresses();
#endif
    emit changed();
}

bool ToolsUiController::canAddTile() const
{
#ifdef Q_OS_ANDROID
    return AndroidController::instance()->canAddTile();
#else
    return false;
#endif
}

void ToolsUiController::addTile() const
{
#ifdef Q_OS_ANDROID
    AndroidController::instance()->addTile();
#endif
}
