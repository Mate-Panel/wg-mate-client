#include "protocolUiController.h"

#include <algorithm>

#include <QGuiApplication>

#include "core/controllers/panel/panelSubscriptionController.h"
#include "core/repositories/secureAppSettingsRepository.h"
#include "ui/controllers/connectionUiController.h"
#include "ui/controllers/serversUiController.h"
#include "ui/controllers/smartConnectUiController.h"

namespace
{
    constexpr int attemptTimeoutMsecs = 12000;
    constexpr int settleMsecs = 300;
    constexpr int countdownSeconds = 3;
}

ProtocolUiController::ProtocolUiController(ConnectionUiController *connectionController, ServersUiController *serversController,
                                           SmartConnectUiController *smartConnectController,
                                           PanelSubscriptionController *panelSubscriptionController,
                                           SecureAppSettingsRepository *appSettingsRepository, QObject *parent)
    : QObject(parent),
      m_connectionController(connectionController),
      m_serversController(serversController),
      m_smartConnectController(smartConnectController),
      m_panelSubscriptionController(panelSubscriptionController),
      m_appSettingsRepository(appSettingsRepository)
{
    m_timeout.setSingleShot(true);
    m_countdown.setInterval(1000);
    connect(&m_timeout, &QTimer::timeout, this, &ProtocolUiController::onTimeout);
    connect(&m_countdown, &QTimer::timeout, this, &ProtocolUiController::onCountdown);
    connect(m_connectionController, &ConnectionUiController::connectionStateChanged, this, &ProtocolUiController::onStateChanged);
    connect(m_connectionController, &ConnectionUiController::connectionErrorOccurred, this, [this]() {
        if (m_timeout.isActive()) {
            onAttemptFailed();
        }
    });
}

bool ProtocolUiController::isAutomatic() const
{
    return m_appSettingsRepository->isAutoProtocol();
}

void ProtocolUiController::setAutomatic(bool automatic)
{
    if (automatic == isAutomatic()) {
        return;
    }
    m_appSettingsRepository->setAutoProtocol(automatic);
    if (!automatic) {
        stop();
    }
    emit automaticChanged();
}

bool ProtocolUiController::isRunning() const
{
    return m_running;
}

bool ProtocolUiController::isWaiting() const
{
    return !m_nextId.isEmpty();
}

QString ProtocolUiController::nextId() const
{
    return m_nextId;
}

void ProtocolUiController::selectProtocol(const QString &serverId)
{
    setAutomatic(false);
    stop();
    if (serverId != m_serversController->getDefaultServerId()) {
        m_connectionController->switchServer(serverId);
    }
}

void ProtocolUiController::cancel()
{
    stop();
    if (m_connectionController->isConnectionInProgress()) {
        m_connectionController->closeConnection();
    }
}

void ProtocolUiController::stop()
{
    m_failedIds.clear();
    finish();
}

void ProtocolUiController::finish()
{
    ++m_runId;
    m_timeout.stop();
    m_countdown.stop();
    m_running = false;
    m_nextId.clear();
    emit progressChanged();
}

QStringList ProtocolUiController::untriedIds() const
{
    const QString currentId = m_serversController->getDefaultServerId();
    const PanelServerRef current = m_panelSubscriptionController->serverRef(currentId);
    QStringList ids;
    for (int i = 0; i < m_serversController->getServersCount(); ++i) {
        const QString id = m_serversController->getServerId(i);
        const PanelServerRef server = m_panelSubscriptionController->serverRef(id);
        if (!current.apiUrl.isEmpty() && id != currentId && !m_failedIds.contains(id) && server.apiUrl == current.apiUrl
            && server.nodeId == current.nodeId) {
            ids.append(id);
        }
    }
    static const QStringList order { QStringLiteral("WireGuard"), QStringLiteral("AmneziaWG"), QStringLiteral("OpenVPN"), QStringLiteral("L2TP") };
    std::sort(ids.begin(), ids.end(), [this](const QString &left, const QString &right) {
        return order.indexOf(m_serversController->serverProtocolName(left)) < order.indexOf(m_serversController->serverProtocolName(right));
    });
    return ids;
}

void ProtocolUiController::onStateChanged()
{
    if (isWaiting() || m_smartConnectController->isRunning()) {
        return;
    }
    if (m_connectionController->isConnecting()) {
        if (m_timeout.isActive() || !isAutomatic()) {
            return;
        }
        if (!m_running) {
            m_failedIds.clear();
            m_running = !untriedIds().isEmpty();
            m_originalId = m_serversController->getDefaultServerId();
        }
        if (!m_running) {
            emit progressChanged();
            return;
        }
        m_extended = false;
        m_timeout.start(attemptTimeoutMsecs);
        emit progressChanged();
    } else if (m_running && m_connectionController->isConnected()) {
        finish();
    } else if (m_running && m_timeout.isActive() && !m_connectionController->isConnectionInProgress()) {
        onAttemptFailed();
    } else if (m_running && !m_connectionController->isPreparing() && !m_connectionController->isCancellable()) {
        stop();
    }
}

void ProtocolUiController::onTimeout()
{
    if (!m_extended && QGuiApplication::applicationState() != Qt::ApplicationActive) {
        m_extended = true;
        m_timeout.start(attemptTimeoutMsecs);
        return;
    }
    onAttemptFailed();
}

void ProtocolUiController::onAttemptFailed()
{
    m_timeout.stop();
    const QStringList nextIds = untriedIds();
    m_failedIds.append(m_serversController->getDefaultServerId());
    m_nextId = nextIds.isEmpty() ? m_originalId : nextIds.first();
    m_secondsLeft = nextIds.isEmpty() ? 0 : countdownSeconds;
    emit progressChanged();

    if (m_connectionController->isConnectionInProgress()) {
        m_connectionController->closeConnection();
    }
    if (nextIds.isEmpty()) {
        connectNext();
    } else {
        m_countdown.start();
    }
}

void ProtocolUiController::onCountdown()
{
    --m_secondsLeft;
    emit progressChanged();
    if (m_secondsLeft == 0) {
        m_countdown.stop();
        connectNext();
    }
}

void ProtocolUiController::connectNext()
{
    const int runId = m_runId;
    QTimer::singleShot(settleMsecs, this, [this, runId]() {
        if (runId != m_runId) {
            return;
        }
        if (m_connectionController->isConnectionInProgress()) {
            connectNext();
            return;
        }
        const QString serverId = m_nextId;
        m_nextId.clear();
        m_connectionController->switchServer(serverId);
        if (m_failedIds.contains(serverId)) {
            finish();
            emit nothingConnected();
            return;
        }
        emit progressChanged();
        m_connectionController->toggleConnection();
    });
}
