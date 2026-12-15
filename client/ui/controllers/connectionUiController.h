#ifndef CONNECTIONUICONTROLLER_H
#define CONNECTIONUICONTROLLER_H

#include <QElapsedTimer>
#include <QObject>

#include "core/controllers/connectionController.h"
#include "core/utils/errorCodes.h"
#include "core/utils/routeModes.h"
#include "core/utils/commonStructs.h"
#include "core/protocols/vpnProtocol.h"
#include "core/controllers/serversController.h"

class ConnectionUiController : public QObject
{
    Q_OBJECT

public:
    Q_PROPERTY(bool isConnected READ isConnected NOTIFY connectionStateChanged)
    Q_PROPERTY(bool isConnectionInProgress READ isConnectionInProgress NOTIFY connectionStateChanged)
    Q_PROPERTY(bool isCancellable READ isCancellable NOTIFY connectionStateChanged)
    Q_PROPERTY(QString connectionStateText READ connectionStateText NOTIFY connectionStateChanged)
    Q_PROPERTY(double connectedAt MEMBER m_connectedAt NOTIFY trafficChanged)
    Q_PROPERTY(double downloadMbps MEMBER m_downloadMbps NOTIFY trafficChanged)
    Q_PROPERTY(double uploadMbps MEMBER m_uploadMbps NOTIFY trafficChanged)

    explicit ConnectionUiController(ConnectionController* connectionController,
                                    ServersController* serversController,
                                    QObject *parent = nullptr);

    ~ConnectionUiController() = default;

    bool isConnected() const;
    bool isConnectionInProgress() const;
    bool isCancellable() const;
    bool isPreparing() const;
    QString connectionStateText() const;

public slots:
    void toggleConnection();

    void openConnection();
    void closeConnection();
    void switchServer(const QString &serverId);

    bool isRevokeBlockedDuringActiveConnection(const QString &serverId, int containerIndex, const QString &clientId) const;

    ErrorCode getLastConnectionError();
    void onConnectionStateChanged(Vpn::ConnectionState state);
    void onStatisticsUpdated(quint64 rxBytes, quint64 txBytes, qint64 connectedAt);

    void onTranslationsUpdated();

signals:
    void connectionStateChanged();
    void trafficChanged();

    void connectionErrorOccurred(ErrorCode errorCode);

    void connectButtonClicked();
    void preparingConfig();
    void prepareConfig();
    void noInstalledContainers();

private:
    Vpn::ConnectionState getCurrentConnectionState();
    void notifyConnectionBlocked(ErrorCode errorCode);

    ConnectionController* m_connectionController;
    ServersController* m_serversController;

    bool m_isConnected = false;
    bool m_isConnectionInProgress = false;
    bool m_reconnectPending = false;
    QString m_connectionStateText = tr("Connect");

    Vpn::ConnectionState m_state;

    QElapsedTimer m_statisticsTimer;
    quint64 m_rxBytes = 0;
    quint64 m_txBytes = 0;
    double m_connectedAt = 0;
    double m_downloadMbps = 0;
    double m_uploadMbps = 0;
};

#endif
