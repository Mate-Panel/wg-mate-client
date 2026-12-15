#ifndef SMARTCONNECTUICONTROLLER_H
#define SMARTCONNECTUICONTROLLER_H

#include <QElapsedTimer>
#include <QHash>
#include <QObject>
#include <QStringList>
#include <QTimer>

#include "core/utils/latencyProbe.h"

class ConnectionUiController;
class ServersUiController;
class SecureAppSettingsRepository;

class SmartConnectUiController : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool running READ isRunning NOTIFY progressChanged)
    Q_PROPERTY(bool finishing READ isFinishing NOTIFY progressChanged)
    Q_PROPERTY(int step READ step NOTIFY progressChanged)
    Q_PROPERTY(int total READ total NOTIFY progressChanged)

public:
    SmartConnectUiController(ConnectionUiController *connectionController, ServersUiController *serversController,
                             SecureAppSettingsRepository *appSettingsRepository, QObject *parent = nullptr);

    bool isRunning() const;
    bool isFinishing() const;
    int step() const;
    int total() const;

public slots:
    void start();
    void cancel();
    void stop();

signals:
    void progressChanged();
    void bestFound(const QString &serverName, int latencyMsecs);
    void nothingFound();

private:
    enum class Phase { Idle, Connecting, Measuring, Finishing };

    void testNext();
    void connectTo(const QString &serverId);
    void measure();
    void finishServer(int latencyMsecs, int score = 0);
    void finish();
    void onConnected();
    void onTimeout();
    void setPhase(Phase phase);

    ConnectionUiController *m_connectionController;
    ServersUiController *m_serversController;
    SecureAppSettingsRepository *m_appSettingsRepository;

    LatencyProbe m_probe;
    QTimer m_timeout;
    QElapsedTimer m_elapsed;
    QStringList m_serverIds;
    QHash<QString, int> m_latencies;
    QHash<QString, int> m_scores;
    QString m_originalServerId;
    QString m_targetId;
    Phase m_phase = Phase::Idle;
    bool m_wasConnected = false;
    int m_index = -1;
    int m_runId = 0;
    int m_permissionWaits = 0;
};

#endif // SMARTCONNECTUICONTROLLER_H
