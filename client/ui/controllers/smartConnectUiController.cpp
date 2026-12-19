#include "smartConnectUiController.h"

#include <QGuiApplication>

#include "core/repositories/secureAppSettingsRepository.h"
#include "ui/controllers/connectionUiController.h"
#include "ui/controllers/latencyUiController.h"
#include "ui/controllers/serversUiController.h"

namespace
{
    constexpr int connectTimeoutMsecs = 10000;
    constexpr int settleMsecs = 300;
    constexpr int maxPermissionWaits = 6;
    constexpr int measureAttempts = 6;
    constexpr int jitterWeight = 2;
    constexpr int lossPenaltyMsecs = 300;
}

SmartConnectUiController::SmartConnectUiController(ConnectionUiController *connectionController, ServersUiController *serversController,
                                                   SecureAppSettingsRepository *appSettingsRepository, QObject *parent)
    : QObject(parent),
      m_connectionController(connectionController),
      m_serversController(serversController),
      m_appSettingsRepository(appSettingsRepository)
{
    m_timeout.setSingleShot(true);
    connect(&m_timeout, &QTimer::timeout, this, &SmartConnectUiController::onTimeout);
    connect(m_connectionController, &ConnectionUiController::connectionStateChanged, this, [this]() {
        if (m_connectionController->isConnected()) {
            onConnected();
        }
    });
    connect(m_connectionController, &ConnectionUiController::connectionErrorOccurred, this, [this]() {
        if (m_phase == Phase::Connecting) {
            finishServer(-1);
        }
    });
}

bool SmartConnectUiController::isRunning() const
{
    return m_phase != Phase::Idle;
}

bool SmartConnectUiController::isFinishing() const
{
    return m_phase == Phase::Finishing;
}

int SmartConnectUiController::step() const
{
    return qBound(1, m_index + 1, qMax(1, total()));
}

int SmartConnectUiController::total() const
{
    return m_serverIds.size();
}

void SmartConnectUiController::start()
{
    if (isRunning()) {
        return;
    }

    m_serverIds.clear();
    m_originalServerId = m_serversController->getDefaultServerId();
    const QString protocol = m_serversController->serverProtocolName(m_originalServerId);
    for (int i = 0; i < m_serversController->getServersCount(); ++i) {
        const QString serverId = m_serversController->getServerId(i);
        if (m_appSettingsRepository->isAutoProtocol() || m_serversController->serverProtocolName(serverId) == protocol) {
            m_serverIds.append(serverId);
        }
    }
    m_wasConnected = m_connectionController->isConnected();
    m_serverIds.move(m_serverIds.indexOf(m_originalServerId), 0);
    m_latencies.clear();
    m_scores.clear();
    m_permissionWaits = 0;
    m_index = -1;
    ++m_runId;
    testNext();
}

void SmartConnectUiController::cancel()
{
    if (!isRunning()) {
        return;
    }
    stop();
    const bool active = m_connectionController->isConnected() || m_connectionController->isConnectionInProgress();
    if (m_wasConnected) {
        if (!m_connectionController->isConnected() || m_serversController->getDefaultServerId() != m_originalServerId) {
            m_connectionController->switchServer(m_originalServerId);
            if (!active) {
                m_connectionController->toggleConnection();
            }
        }
        return;
    }
    if (active) {
        m_connectionController->closeConnection();
    }
    m_serversController->setDefaultServer(m_originalServerId);
}

void SmartConnectUiController::stop()
{
    ++m_runId;
    m_timeout.stop();
    setPhase(Phase::Idle);
}

void SmartConnectUiController::testNext()
{
    if (++m_index >= m_serverIds.size()) {
        finish();
        return;
    }
    setPhase(Phase::Connecting);
    connectTo(m_serverIds.at(m_index));
}

void SmartConnectUiController::connectTo(const QString &serverId)
{
    if (m_connectionController->isPreparing()) {
        const int runId = m_runId;
        QTimer::singleShot(settleMsecs, this, [this, serverId, runId]() {
            if (runId == m_runId) {
                connectTo(serverId);
            }
        });
        return;
    }

    m_targetId = serverId;
    m_elapsed.start();
    if (m_connectionController->isConnected() && m_serversController->getDefaultServerId() == serverId) {
        onConnected();
        return;
    }
    m_timeout.start(connectTimeoutMsecs);

    const bool active = m_connectionController->isConnected() || m_connectionController->isConnectionInProgress();
    m_connectionController->switchServer(serverId);
    if (!active) {
        m_connectionController->toggleConnection();
    }
}

void SmartConnectUiController::onConnected()
{
    if (m_serversController->getDefaultServerId() != m_targetId) {
        return;
    }
    if (m_phase == Phase::Connecting) {
        m_timeout.stop();
        if (!LatencyUiController::probeUsesTunnel(m_appSettingsRepository)) {
            const int elapsedMsecs = static_cast<int>(m_elapsed.elapsed());
            finishServer(elapsedMsecs, elapsedMsecs);
            return;
        }
        setPhase(Phase::Measuring);
        const int runId = m_runId;
        QTimer::singleShot(settleMsecs, this, [this, runId]() {
            if (runId == m_runId) {
                measure();
            }
        });
    } else if (m_phase == Phase::Finishing) {
        const int latency = LatencyUiController::probeUsesTunnel(m_appSettingsRepository) ? m_latencies.value(m_targetId) : 0;
        stop();
        emit bestFound(m_serversController->serverTitle(m_targetId) + QStringLiteral(" · ") + m_serversController->serverProtocolName(m_targetId),
                       latency);
    }
}

void SmartConnectUiController::measure()
{
    const int runId = m_runId;
    m_probe.abort();
    m_probe.measure(measureAttempts, [this, runId](const ConnectionQuality &quality) {
        if (runId == m_runId && m_phase == Phase::Measuring) {
            finishServer(quality.latencyMsecs,
                         quality.latencyMsecs + jitterWeight * quality.jitterMsecs + lossPenaltyMsecs * quality.losses);
        }
    });
}

void SmartConnectUiController::finishServer(int latencyMsecs, int score)
{
    m_timeout.stop();
    if (latencyMsecs < 0) {
        m_latencies.remove(m_targetId);
    } else {
        m_latencies.insert(m_targetId, latencyMsecs);
        m_scores.insert(m_targetId, score);
    }
    setPhase(Phase::Measuring);

    const int runId = ++m_runId;
    QTimer::singleShot(settleMsecs, this, [this, runId]() {
        if (runId == m_runId) {
            testNext();
        }
    });
}

void SmartConnectUiController::finish()
{
    QString bestId;
    for (const QString &serverId : m_serverIds) {
        if (m_latencies.contains(serverId) && (bestId.isEmpty() || m_scores.value(serverId) < m_scores.value(bestId))) {
            bestId = serverId;
        }
    }
    if (bestId.isEmpty()) {
        cancel();
        emit nothingFound();
        return;
    }

    setPhase(Phase::Finishing);
    if (m_connectionController->isConnected() && m_targetId == bestId) {
        onConnected();
        return;
    }
    connectTo(bestId);
}

void SmartConnectUiController::onTimeout()
{
    if (m_phase == Phase::Finishing) {
        stop();
        return;
    }
    if (m_latencies.isEmpty() && QGuiApplication::applicationState() != Qt::ApplicationActive && ++m_permissionWaits <= maxPermissionWaits) {
        m_timeout.start(connectTimeoutMsecs);
        return;
    }
    finishServer(-1);
}

void SmartConnectUiController::setPhase(Phase phase)
{
    m_phase = phase;
    emit progressChanged();
}
