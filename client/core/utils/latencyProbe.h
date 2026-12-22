#ifndef LATENCYPROBE_H
#define LATENCYPROBE_H

#include <functional>

#include <QNetworkAccessManager>
#include <QObject>

struct ConnectionQuality
{
    int latencyMsecs = -1;
    int jitterMsecs = 0;
    int losses = 0;
};

class LatencyProbe : public QObject
{
    Q_OBJECT

public:
    explicit LatencyProbe(QObject *parent = nullptr);

    void measure(int attempts, const std::function<void(const ConnectionQuality &)> &onDone);
    void abort();

private:
    void warmUp(int attempts, int triesLeft, const std::function<void(const ConnectionQuality &)> &onDone);
    void request(int attemptsLeft, const std::function<void(const ConnectionQuality &)> &onDone);
    void send(int timeoutMsecs, const std::function<void(int)> &onReply);

    QNetworkAccessManager m_network;
    QList<int> m_samples;
    int m_losses = 0;
    int m_runId = 0;
};

#endif // LATENCYPROBE_H
