#ifndef PANELSUBSCRIPTIONCONTROLLER_H
#define PANELSUBSCRIPTIONCONTROLLER_H

#include <functional>

#include <QElapsedTimer>
#include <QJsonArray>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QObject>
#include <QTimer>
#include <QUrl>

class SecureServersRepository;
class SecureAppSettingsRepository;
class ImportController;

struct PanelAccount
{
    QUrl baseUrl;
    QString token;
    QString brandName;
    QString supportUrl;
    QString username;
    QString status;
    qint64 usedBytes = 0;
    qint64 quotaBytes = -1;
    QString expiresAt;
    int holdDays = 0;
    QJsonArray configs;
    bool ended = false;
};

struct PanelServerRef
{
    QString apiUrl;
    QString nodeId;
};

class PanelSubscriptionController : public QObject
{
    Q_OBJECT

public:
    PanelSubscriptionController(SecureServersRepository *serversRepository, SecureAppSettingsRepository *appSettingsRepository,
                                ImportController *importController, QObject *parent = nullptr);

    static bool parseLink(const QString &link, QUrl &baseUrl, QString &token);

    void fetchAccount(const QString &link);
    int saveAccount(const PanelAccount &account, bool restoreHidden = false);
    void refreshAll();
    void refreshUsage(const std::function<void(bool)> &onDone = [](bool) {});
    void removeAll();
    bool isRefreshing() const;
    static PanelAccount accountFromRecord(const QJsonObject &record);
    PanelAccount savedAccount(const QString &serverId) const;
    QJsonArray savedRecords() const;
    QJsonObject findRecord(const QUrl &baseUrl, const QString &token) const;
    PanelServerRef serverRef(const QString &serverId) const;
    QJsonObject savedLocationState(const PanelServerRef &server) const;
    void saveLocationState(const PanelServerRef &server, const QJsonObject &state);
    void requestJson(const QByteArray &method, const QUrl &url, const QJsonObject &body,
                     const std::function<void(int, const QJsonObject &)> &onDone);

signals:
    void accountFetched(const PanelAccount &account);
    void accountFetchFailed(const QString &message);
    void savedAccountsChanged();
    void refreshStarted();
    void refreshFinished(bool success);

private:
    void requestAccount(const QUrl &baseUrl, const QString &token,
                        const std::function<void(const PanelAccount &)> &onSuccess,
                        const std::function<void(const QString &)> &onFailure);
    void getJson(const QUrl &url, const std::function<void(int, const QJsonObject &)> &onDone);
    void saveUsage(const QUrl &baseUrl, const QString &token, const QJsonObject &user);
    void storeRecord(const QJsonObject &record);
    void finishRefresh(bool success);

    SecureServersRepository *m_serversRepository;
    SecureAppSettingsRepository *m_appSettingsRepository;
    ImportController *m_importController;
    QNetworkAccessManager m_network;
    QTimer m_refreshTimer;
    QTimer m_usageTimer;
    QElapsedTimer m_lastRefresh;
    bool m_syncing = false;
    int m_pendingRefreshes = 0;
    bool m_refreshFailed = false;
};

#endif // PANELSUBSCRIPTIONCONTROLLER_H
