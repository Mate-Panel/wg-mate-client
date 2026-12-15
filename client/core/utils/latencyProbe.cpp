#include "latencyProbe.h"

#include <QElapsedTimer>
#include <QNetworkReply>
#include <QNetworkRequest>

namespace
{
    constexpr int timeoutMsecs = 4000;
    constexpr int attempts = 3;
}

LatencyProbe::LatencyProbe(QObject *parent) : QObject(parent)
{
}

void LatencyProbe::measure(const std::function<void(int)> &onDone)
{
    ++m_runId;
    request(0, -1, onDone);
}

void LatencyProbe::abort()
{
    ++m_runId;
    m_network.clearConnectionCache();
}

void LatencyProbe::request(int attempt, int bestMsecs, const std::function<void(int)> &onDone)
{
    QNetworkRequest networkRequest(QUrl(QStringLiteral("https://cp.cloudflare.com/generate_204")));
    networkRequest.setTransferTimeout(timeoutMsecs);
    networkRequest.setAttribute(QNetworkRequest::CacheLoadControlAttribute, QNetworkRequest::AlwaysNetwork);

    QElapsedTimer timer;
    timer.start();
    const int runId = m_runId;
    QNetworkReply *reply = m_network.get(networkRequest);
    connect(reply, &QNetworkReply::finished, this, [this, reply, timer, attempt, bestMsecs, onDone, runId]() {
        reply->deleteLater();
        if (runId != m_runId) {
            return;
        }
        if (reply->error() != QNetworkReply::NoError) {
            onDone(-1);
            return;
        }
        const int elapsed = static_cast<int>(timer.elapsed());
        const int best = attempt == 0 ? -1 : bestMsecs < 0 ? elapsed : qMin(bestMsecs, elapsed);
        if (attempt + 1 < attempts) {
            request(attempt + 1, best, onDone);
        } else {
            onDone(best);
        }
    });
}
