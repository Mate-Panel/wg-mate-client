#include "latencyUiController.h"

#include "core/repositories/secureAppSettingsRepository.h"
#include "core/utils/routeModes.h"
#include "ui/controllers/connectionUiController.h"

using namespace amnezia;

namespace
{
    constexpr int measureAttempts = 2;
}

LatencyUiController::LatencyUiController(ConnectionUiController *connectionController, SecureAppSettingsRepository *appSettingsRepository,
                                         QObject *parent)
    : QObject(parent), m_connectionController(connectionController), m_appSettingsRepository(appSettingsRepository)
{
    connect(m_connectionController, &ConnectionUiController::connectionStateChanged, this, [this]() {
        if (!m_connectionController->isConnected()) {
            reset();
        }
    });
}

bool LatencyUiController::probeUsesTunnel(const SecureAppSettingsRepository *appSettingsRepository)
{
    const bool onlyListedApps = appSettingsRepository->isAppsSplitTunnelingEnabled()
            && appSettingsRepository->appsRouteMode() == AppsRouteMode::VpnOnlyForwardApps;
    const bool onlyListedSites = appSettingsRepository->isSitesSplitTunnelingEnabled()
            && appSettingsRepository->routeMode() == RouteMode::VpnOnlyForwardSites;
    return !onlyListedApps && !onlyListedSites;
}

int LatencyUiController::latency() const
{
    return m_latency;
}

bool LatencyUiController::isMeasuring() const
{
    return m_measuring;
}

void LatencyUiController::measure()
{
    if (m_measuring || !m_connectionController->isConnected() || !probeUsesTunnel(m_appSettingsRepository)) {
        return;
    }
    update(m_latency, true);
    m_probe.measure(measureAttempts, [this](const ConnectionQuality &quality) { update(quality.latencyMsecs, false); });
}

void LatencyUiController::reset()
{
    m_probe.abort();
    update(0, false);
}

void LatencyUiController::update(int latencyMsecs, bool measuring)
{
    if (m_latency == latencyMsecs && m_measuring == measuring) {
        return;
    }
    m_latency = latencyMsecs;
    m_measuring = measuring;
    emit latencyChanged();
}
