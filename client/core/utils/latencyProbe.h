#ifndef LATENCYPROBE_H
#define LATENCYPROBE_H

#include <functional>

#include <QNetworkAccessManager>
#include <QObject>

class LatencyProbe : public QObject
{
    Q_OBJECT

public:
    explicit LatencyProbe(QObject *parent = nullptr);

    void measure(const std::function<void(int)> &onDone);
    void abort();

private:
    void request(int attempt, int bestMsecs, const std::function<void(int)> &onDone);

    QNetworkAccessManager m_network;
    int m_runId = 0;
};

#endif // LATENCYPROBE_H
