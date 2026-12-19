#ifndef LATENCYUICONTROLLER_H
#define LATENCYUICONTROLLER_H

#include <QObject>

#include "core/utils/latencyProbe.h"

class ConnectionUiController;
class SecureAppSettingsRepository;

class LatencyUiController : public QObject
{
    Q_OBJECT

    Q_PROPERTY(int latency READ latency NOTIFY latencyChanged)
    Q_PROPERTY(bool measuring READ isMeasuring NOTIFY latencyChanged)
    Q_PROPERTY(bool available READ isAvailable NOTIFY latencyChanged)

public:
    LatencyUiController(ConnectionUiController *connectionController, SecureAppSettingsRepository *appSettingsRepository,
                        QObject *parent = nullptr);

    static bool probeUsesTunnel(const SecureAppSettingsRepository *appSettingsRepository);

    int latency() const;
    bool isMeasuring() const;
    bool isAvailable() const;

public slots:
    void measure();
    void reset();

signals:
    void latencyChanged();

private:
    void update(int latencyMsecs, bool measuring);

    ConnectionUiController *m_connectionController;
    SecureAppSettingsRepository *m_appSettingsRepository;
    LatencyProbe m_probe;
    int m_latency = 0;
    bool m_measuring = false;
};

#endif // LATENCYUICONTROLLER_H
