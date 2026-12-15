#include "serversUiController.h"

#include "core/utils/containerEnum.h"
#include "core/utils/flagEmoji.h"
#include "core/utils/containers/containerUtils.h"
#include "core/utils/protocolEnum.h"
#include "core/models/protocolConfig.h"
#include "core/models/containerConfig.h"
#include "core/models/protocols/awgProtocolConfig.h"
#include "core/utils/constants/protocolConstants.h"

using namespace amnezia;

namespace {
int rowForServerId(const QVector<ServerDescription> &list, const QString &serverId)
{
    if (serverId.isEmpty()) {
        return -1;
    }
    for (int i = 0; i < list.size(); ++i) {
        if (list.at(i).serverId == serverId) {
            return i;
        }
    }
    return -1;
}

const ServerDescription &emptyServerDescription()
{
    static const ServerDescription s_emptyDescription;
    return s_emptyDescription;
}
} // namespace
ServersUiController::ServersUiController(ServersController* serversController,
                                         SettingsController* settingsController,
                                         ServersModel* serversModel,
                                         QObject *parent)
    : QObject(parent),
      m_serversController(serversController),
      m_settingsController(settingsController),
      m_serversModel(serversModel)
{
}

void ServersUiController::removeServer(const QString &serverId)
{
    if (serverId.isEmpty()) {
        return;
    }
    m_serversController->removeServer(serverId);
    updateModel();
}

void ServersUiController::removeServerAtIndex(int index)
{
    const QString serverId = getServerId(index);
    if (!serverId.isEmpty()) {
        removeServer(serverId);
    }
}

void ServersUiController::setDefaultServerAtIndex(int index)
{
    const QString serverId = getServerId(index);
    if (!serverId.isEmpty()) {
        setDefaultServer(serverId);
    }
}

void ServersUiController::editServerName(const QString &serverId, const QString &name)
{
    if (serverId.isEmpty()) {
        return;
    }

    if (!m_serversController->renameServer(serverId, name)) {
        return;
    }
    updateModel();
}

void ServersUiController::setDefaultServer(const QString &serverId)
{
    if (serverId.isEmpty()) {
        return;
    }
    m_serversController->setDefaultServer(serverId);
}

void ServersUiController::onDefaultServerChanged(const QString &defaultServerId)
{
    m_serversModel->setDefaultServerId(defaultServerId);
    emit defaultServerIdChanged(defaultServerId);
}

void ServersUiController::updateModel()
{
    QVector<ServerDescription> descriptions = m_serversController->buildServerDescriptions();

    const QString defaultServerId = m_serversController->getDefaultServerId();

    m_orderedServerDescriptions = descriptions;

    if (m_orderedServerDescriptions.isEmpty()) {
        if (!m_processedServerId.isEmpty()) {
            setProcessedServerId(QString());
        }
    } else if (!m_processedServerId.isEmpty()) {
        const int row = rowForServerId(m_orderedServerDescriptions, m_processedServerId);
        if (row < 0) {
            setProcessedServerId(QString());
        }
    }

    m_serversModel->updateModel(m_orderedServerDescriptions, defaultServerId);

    emit defaultServerIdChanged(defaultServerId);
}

QString ServersUiController::getDefaultServerId() const
{
    return m_serversController->getDefaultServerId();
}

QString ServersUiController::getDefaultServerName() const
{
    return serverName(getDefaultServerId());
}

QString ServersUiController::getDefaultServerDefaultContainerName() const
{
    return serverProtocolName(getDefaultServerId());
}

QString ServersUiController::serverProtocolName(const QString &serverId) const
{
    const auto &description = serverDescriptionById(serverId);
    if (description.serverId.isEmpty()) {
        return QString();
    }
    return ContainerUtils::containerHumanNames().value(description.defaultContainer);
}

QString ServersUiController::serverTitle(const QString &serverId) const
{
    const QString name = serverName(serverId);
    const QString suffix = QStringLiteral(" · ") + serverProtocolName(serverId);
    const QString title = flagEmoji::withoutFlags(name.endsWith(suffix) ? name.chopped(suffix.size()) : name);
    return title.isEmpty() ? serverProtocolName(serverId) : title;
}

QString ServersUiController::serverFlag(const QString &serverId) const
{
    return flagEmoji::countryCode(serverName(serverId)).toLower();
}

QString ServersUiController::getDefaultServerDescriptionCollapsed() const
{
    return serverDescriptionById(getDefaultServerId()).collapsedServerDescription;
}

QString ServersUiController::getDefaultServerDescriptionExpanded() const
{
    return serverDescriptionById(getDefaultServerId()).expandedServerDescription;
}

bool ServersUiController::isDefaultServerDefaultContainerHasSplitTunneling() const
{
    const QString defaultServerId = m_serversController->getDefaultServerId();
    const DockerContainer defaultContainer = m_serversController->getDefaultContainer(defaultServerId);
    const ContainerConfig containerConfig = m_serversController->getContainerConfig(defaultServerId, defaultContainer);
    
    if (defaultContainer == DockerContainer::Awg || defaultContainer == DockerContainer::WireGuard) {
        auto hasSplitTunnelingFromAllowedIps = [](const QStringList& allowedIps, const QString& nativeConfig) -> bool {
            bool hasSplitTunneling = !allowedIps.isEmpty() && !allowedIps.contains("0.0.0.0/0");
            if (!hasSplitTunneling && !nativeConfig.isEmpty()) {
                hasSplitTunneling = nativeConfig.contains("AllowedIPs") 
                    && !nativeConfig.contains("AllowedIPs = 0.0.0.0/0, ::/0");
            }
            return hasSplitTunneling;
        };
        
        if (defaultContainer == DockerContainer::Awg) {
            if (const auto* awgConfig = containerConfig.getAwgProtocolConfig()) {
                if (awgConfig->hasClientConfig()) {
                    return hasSplitTunnelingFromAllowedIps(
                        awgConfig->clientConfig->allowedIps,
                        awgConfig->clientConfig->nativeConfig
                    );
                }
            }
        } else if (defaultContainer == DockerContainer::WireGuard) {
            if (const auto* wgConfig = containerConfig.getWireGuardProtocolConfig()) {
                if (wgConfig->hasClientConfig()) {
                    return hasSplitTunnelingFromAllowedIps(
                        wgConfig->clientConfig->allowedIps,
                        wgConfig->clientConfig->nativeConfig
                    );
                }
            }
        }
        return false;
    } else if (defaultContainer == DockerContainer::OpenVpn) {
        if (const auto* ovpnConfig = containerConfig.getOpenVpnProtocolConfig()) {
            if (ovpnConfig->hasClientConfig()) {
                return !ovpnConfig->clientConfig->nativeConfig.isEmpty() 
                    && !ovpnConfig->clientConfig->nativeConfig.contains("redirect-gateway");
            }
        }
    }
    return false;
}

QString ServersUiController::serverName(const QString &serverId) const
{
    return serverDescriptionById(serverId).serverName;
}

QString ServersUiController::serverHostName(const QString &serverId) const
{
    return serverDescriptionById(serverId).hostName;
}

QString ServersUiController::getProcessedServerId() const
{
    return m_processedServerId;
}

void ServersUiController::setProcessedServerId(const QString &serverId)
{
    const int newIndex = serverId.isEmpty() ? -1 : serverIndexForId(serverId);
    const QString normalizedServerId = newIndex >= 0 ? serverId : QString();

    if (m_processedServerId != normalizedServerId) {
        m_processedServerId = normalizedServerId;
        emit processedServerIdChanged(m_processedServerId);
    }
}

const ServerDescription &ServersUiController::processedServerDescription() const
{
    return serverDescriptionById(m_processedServerId);
}

const ServerDescription &ServersUiController::serverDescriptionById(const QString &serverId) const
{
    for (const auto &description : m_orderedServerDescriptions) {
        if (description.serverId == serverId) {
            return description;
        }
    }
    return emptyServerDescription();
}

QString ServersUiController::getServerId(int index) const
{
    if (index < 0 || index >= m_orderedServerDescriptions.size()) {
        return QString();
    }
    return m_orderedServerDescriptions.at(index).serverId;
}

int ServersUiController::getServerIndexById(const QString &serverId) const
{
    return rowForServerId(m_orderedServerDescriptions, serverId);
}

int ServersUiController::getServersCount() const
{
    return m_orderedServerDescriptions.size();
}

int ServersUiController::serverIndexForId(const QString &serverId) const
{
    return rowForServerId(m_orderedServerDescriptions, serverId);
}
