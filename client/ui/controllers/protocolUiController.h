#ifndef PROTOCOLUICONTROLLER_H
#define PROTOCOLUICONTROLLER_H

#include <QObject>
#include <QStringList>
#include <QTimer>

class ConnectionUiController;
class PanelSubscriptionController;
class SecureAppSettingsRepository;
class ServersUiController;
class SmartConnectUiController;

class ProtocolUiController : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool automatic READ isAutomatic WRITE setAutomatic NOTIFY automaticChanged)
    Q_PROPERTY(bool waiting READ isWaiting NOTIFY progressChanged)
    Q_PROPERTY(QString nextId READ nextId NOTIFY progressChanged)

public:
    ProtocolUiController(ConnectionUiController *connectionController, ServersUiController *serversController,
                         SmartConnectUiController *smartConnectController, PanelSubscriptionController *panelSubscriptionController,
                         SecureAppSettingsRepository *appSettingsRepository, QObject *parent = nullptr);

    bool isAutomatic() const;
    void setAutomatic(bool automatic);
    bool isRunning() const;
    bool isWaiting() const;
    QString nextId() const;

public slots:
    void selectProtocol(const QString &serverId);
    void cancel();
    void stop();

signals:
    void automaticChanged();
    void progressChanged();
    void nothingConnected();

private:
    QStringList untriedIds() const;
    void onStateChanged();
    void onTimeout();
    void onAttemptFailed();
    void onCountdown();
    void connectNext();
    void finish();

    ConnectionUiController *m_connectionController;
    ServersUiController *m_serversController;
    SmartConnectUiController *m_smartConnectController;
    PanelSubscriptionController *m_panelSubscriptionController;
    SecureAppSettingsRepository *m_appSettingsRepository;

    QTimer m_timeout;
    QTimer m_countdown;
    QStringList m_failedIds;
    QString m_originalId;
    QString m_nextId;
    int m_secondsLeft = 0;
    int m_runId = 0;
    bool m_running = false;
    bool m_extended = false;
};

#endif
