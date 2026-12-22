#include "latencyProbe.h"

#include <algorithm>

#include <QElapsedTimer>
#include <QNetworkReply>
#include <QNetworkRequest>

namespace
{
    constexpr int warmUpTimeoutMsecs = 5000;
    constexpr int warmUpTries = 2;
    constexpr int requestTimeoutMsecs = 2000;
}

LatencyProbe::LatencyProbe(QObject *parent) : QObject(parent)
{
}

void LatencyProbe::measure(int attempts, const std::function<void(const ConnectionQuality &)> &onDone)
{
    ++m_runId;
    m_samples.clear();
    m_losses = 0;
    m_network.clearConnectionCache();
    warmUp(attempts, warmUpTries, onDone);
}

void LatencyProbe::abort()
{
    ++m_runId;
    m_network.clearConnectionCache();
}

void LatencyProbe::warmUp(int attempts, int triesLeft, const std::function<void(const ConnectionQuality &)> &onDone)
{
    send(warmUpTimeoutMsecs, [this, attempts, triesLeft, onDone](int elapsedMsecs) {
        if (elapsedMsecs < 0 && triesLeft > 1) {
            m_network.clearConnectionCache();
            warmUp(attempts, triesLeft - 1, onDone);
        } else if (elapsedMsecs < 0) {
            onDone({});
        } else {
            request(attempts, onDone);
        }
    });
}

void LatencyProbe::request(int attemptsLeft, const std::function<void(const ConnectionQuality &)> &onDone)
{
    send(requestTimeoutMsecs, [this, attemptsLeft, onDone](int elapsedMsecs) {
        if (elapsedMsecs < 0) {
            ++m_losses;
        } else {
            m_samples.append(elapsedMsecs);
        }
        if (attemptsLeft > 1) {
            request(attemptsLeft - 1, onDone);
            return;
        }

        ConnectionQuality quality;
        quality.losses = m_losses;
        if (!m_samples.isEmpty()) {
            quality.latencyMsecs = *std::min_element(m_samples.cbegin(), m_samples.cend());
            for (const int sample : std::as_const(m_samples)) {
                quality.jitterMsecs += sample - quality.latencyMsecs;
            }
            quality.jitterMsecs /= m_samples.size();
        }
        onDone(quality);
    });
}

void LatencyProbe::send(int timeoutMsecs, const std::function<void(int)> &onReply)
{
    QNetworkRequest networkRequest(QUrl(QStringLiteral("https://cp.cloudflare.com/generate_204")));
    networkRequest.setTransferTimeout(timeoutMsecs);
    networkRequest.setAttribute(QNetworkRequest::CacheLoadControlAttribute, QNetworkRequest::AlwaysNetwork);

    QElapsedTimer timer;
    timer.start();
    const int runId = m_runId;
    QNetworkReply *reply = m_network.get(networkRequest);
    connect(reply, &QNetworkReply::finished, this, [this, reply, timer, onReply, runId]() {
        reply->deleteLater();
        if (runId == m_runId) {
            onReply(reply->error() == QNetworkReply::NoError ? static_cast<int>(timer.elapsed()) : -1);
        }
    });
}
