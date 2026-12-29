#include "panelSubscriptionController.h"

#include <memory>

#include <QDateTime>
#include <QGuiApplication>
#include <QJsonDocument>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QSysInfo>
#include <QUrlQuery>

#include "core/controllers/selfhosted/importController.h"
#include "core/repositories/secureAppSettingsRepository.h"
#include "core/repositories/secureServersRepository.h"
#include "core/utils/constants/configKeys.h"
#include "core/utils/containers/containerUtils.h"
#include "core/utils/flagEmoji.h"
#include "core/utils/serverConfigUtils.h"
#include "version.h"

#ifdef Q_OS_ANDROID
    #include <QJniObject>

    #include "platforms/android/android_controller.h"
#endif

using namespace amnezia;

namespace
{
    constexpr int refreshIntervalMsecs = 15 * 60 * 1000;
    constexpr int usageIntervalMsecs = 30 * 1000;
    constexpr int requestTimeoutMsecs = 15000;

    QString apiBase(const QUrl &baseUrl, const QString &token)
    {
        return baseUrl.toString(QUrl::StripTrailingSlash) + QStringLiteral("/api/sub/")
                + QString::fromUtf8(QUrl::toPercentEncoding(token));
    }

    void applyUser(PanelAccount &account, const QJsonObject &user)
    {
        const qint64 quota = user.value(QStringLiteral("quotaBytes")).toVariant().toLongLong();
        account.username = user.value(QStringLiteral("username")).toString();
        account.usedBytes = user.value(QStringLiteral("usedBytes")).toVariant().toLongLong();
        account.quotaBytes = quota > 0 ? quota : -1;
        account.expiresAt = user.value(QStringLiteral("expiresAt")).toString();
        account.holdDays = account.expiresAt.isEmpty() ? user.value(QStringLiteral("holdDays")).toInt() : 0;

        const bool slowsDown = user.value(QStringLiteral("fairUsageBytes")).toVariant().toLongLong() > 0;
        const bool dataEnded = quota > 0 && account.usedBytes >= quota && !slowsDown;
        const bool stoppedForData = user.value(QStringLiteral("disableReason")).toString() == QLatin1String("user_quota");
        const QString status = user.value(QStringLiteral("status")).toString();
        account.status = status != QLatin1String("expired") && (dataEnded || stoppedForData) ? QStringLiteral("dataEnded") : status;
    }

    QString deviceId()
    {
#ifdef Q_OS_ANDROID
        const QJniObject context = QNativeInterface::QAndroidApplication::context();
        const QJniObject resolver = context.callObjectMethod("getContentResolver", "()Landroid/content/ContentResolver;");
        return QJniObject::callStaticObjectMethod("android/provider/Settings$Secure", "getString",
                                                  "(Landroid/content/ContentResolver;Ljava/lang/String;)Ljava/lang/String;",
                                                  resolver.object(), QJniObject::fromString(QStringLiteral("android_id")).object<jstring>())
                .toString();
#else
        return QString::fromLatin1(QSysInfo::machineUniqueId());
#endif
    }

    QString deviceModel()
    {
#ifdef Q_OS_ANDROID
        QString maker = QJniObject::getStaticObjectField<jstring>("android/os/Build", "MANUFACTURER").toString();
        const QString model = QJniObject::getStaticObjectField<jstring>("android/os/Build", "MODEL").toString();
        if (maker.isEmpty() || model.startsWith(maker, Qt::CaseInsensitive)) {
            return model;
        }
        maker[0] = maker.at(0).toUpper();
        return maker + QLatin1Char(' ') + model;
#else
        return QSysInfo::prettyProductName();
#endif
    }

    void setDeviceHeaders(QNetworkRequest &request)
    {
        static const QByteArray id = deviceId().toLatin1();
        static const QByteArray model = QUrl::toPercentEncoding(deviceModel(), " ");
        request.setRawHeader("X-Hwid", id);
        request.setRawHeader("X-Device-Os", QSysInfo::productType().toLatin1());
        request.setRawHeader("X-Ver-Os", QSysInfo::productVersion().toLatin1());
        request.setRawHeader("X-Device-Model", model);
    }
}

PanelSubscriptionController::PanelSubscriptionController(SecureServersRepository *serversRepository,
                                                         SecureAppSettingsRepository *appSettingsRepository,
                                                         ImportController *importController, QObject *parent)
    : QObject(parent),
      m_serversRepository(serversRepository),
      m_appSettingsRepository(appSettingsRepository),
      m_importController(importController)
{
    connect(&m_refreshTimer, &QTimer::timeout, this, [this]() {
        if (QGuiApplication::applicationState() == Qt::ApplicationActive) {
            refreshAll();
        }
    });
    connect(qApp, &QGuiApplication::applicationStateChanged, this, [this](Qt::ApplicationState state) {
        if (state != Qt::ApplicationActive || !m_lastRefresh.isValid()) {
            return;
        }
        if (m_lastRefresh.hasExpired(refreshIntervalMsecs)) {
            refreshAll();
        } else {
            refreshUsage();
        }
    });
    connect(&m_usageTimer, &QTimer::timeout, this, [this]() {
        if (QGuiApplication::applicationState() == Qt::ApplicationActive) {
            refreshUsage();
        }
    });
    m_usageTimer.start(usageIntervalMsecs);
    m_refreshTimer.start(refreshIntervalMsecs);
    QTimer::singleShot(3000, this, &PanelSubscriptionController::refreshAll);

    connect(m_serversRepository, &SecureServersRepository::serverRemoved, this, [this](const QString &serverId) {
        if (m_syncing) {
            return;
        }
        QJsonArray records = m_appSettingsRepository->panelSubscriptions();
        for (int i = 0; i < records.size(); ++i) {
            QJsonObject record = records.at(i).toObject();
            QJsonObject servers = record.value(QStringLiteral("servers")).toObject();
            for (auto it = servers.begin(); it != servers.end(); ++it) {
                if (it.value().toString() != serverId) {
                    continue;
                }
                QJsonArray hidden = record.value(QStringLiteral("hidden")).toArray();
                hidden.append(it.key());
                servers.erase(it);
                record.insert(QStringLiteral("servers"), servers);
                record.insert(QStringLiteral("hidden"), hidden);
                records.replace(i, record);
                m_appSettingsRepository->setPanelSubscriptions(records);
                return;
            }
        }
    });
}

bool PanelSubscriptionController::parseLink(const QString &link, QUrl &baseUrl, QString &token)
{
    QString text = link.trimmed();
    if (text.startsWith(QStringLiteral("matelink://"), Qt::CaseInsensitive)) {
        text = QUrlQuery(QUrl(text)).queryItemValue(QStringLiteral("url"), QUrl::FullyDecoded);
    }

    const QUrl url(text);
    if (!url.isValid() || url.host().isEmpty()
        || (url.scheme() != QLatin1String("https") && url.scheme() != QLatin1String("http"))) {
        return false;
    }

    const QStringList parts = url.path().split(QLatin1Char('/'), Qt::SkipEmptyParts);
    const int subIndex = parts.indexOf(QStringLiteral("sub"));
    if (subIndex < 0 || subIndex + 1 >= parts.size() || parts.at(subIndex + 1) == QLatin1String("settings")) {
        return false;
    }

    QStringList prefix = parts.mid(0, subIndex);
    if (!prefix.isEmpty() && prefix.last() == QLatin1String("api")) {
        prefix.removeLast();
    }

    token = parts.at(subIndex + 1);
    baseUrl = url.adjusted(QUrl::RemovePath | QUrl::RemoveQuery | QUrl::RemoveFragment | QUrl::RemoveUserInfo);
    if (!prefix.isEmpty()) {
        baseUrl.setPath(QLatin1Char('/') + prefix.join(QLatin1Char('/')));
    }
    return !token.isEmpty();
}

void PanelSubscriptionController::fetchAccount(const QString &link)
{
    QUrl baseUrl;
    QString token;
    if (!parseLink(link, baseUrl, token)) {
        emit accountFetchFailed(tr("This is not a valid subscription link."));
        return;
    }

    requestAccount(
            baseUrl, token,
            [this](const PanelAccount &account) {
                if (account.ended) {
                    emit accountFetchFailed(tr("This subscription has expired or run out of data."));
                } else {
                    emit accountFetched(account);
                }
            },
            [this](const QString &message) { emit accountFetchFailed(message); });
}

void PanelSubscriptionController::requestAccount(const QUrl &baseUrl, const QString &token,
                                                 const std::function<void(const PanelAccount &)> &onSuccess,
                                                 const std::function<void(const QString &)> &onFailure)
{
    const QString base = apiBase(baseUrl, token);

    getJson(QUrl(base), [=](int status, const QJsonObject &userJson) {
        if (status == 0) {
            onFailure(tr("Could not reach the panel. Check your internet connection and the link."));
            return;
        }
        if (status == 404) {
            onFailure(tr("This subscription was not found. Check the link."));
            return;
        }
        if (status == 403) {
            onFailure(tr("This subscription has expired or run out of data."));
            return;
        }
        if (status != 200 || !userJson.value(QStringLiteral("data")).isObject()) {
            onFailure(tr("The panel returned an unexpected response."));
            return;
        }

        PanelAccount account;
        account.baseUrl = baseUrl;
        account.token = token;
        applyUser(account, userJson.value(QStringLiteral("data")).toObject());

        getJson(QUrl(base + QStringLiteral("/subscription?format=json")), [=](int subStatus, const QJsonObject &subJson) mutable {
            account.ended = subStatus == 403;
            if (account.ended) {
                account.status = subJson.value(QStringLiteral("reason")).toString() == QLatin1String("quota") ? QStringLiteral("dataEnded")
                                                                                                             : QStringLiteral("expired");
            }
            if (!account.ended && (subStatus != 200 || !subJson.value(QStringLiteral("data")).isObject())) {
                onFailure(tr("Could not load the connection settings from the panel."));
                return;
            }
            account.configs = subJson.value(QStringLiteral("data")).toObject().value(QStringLiteral("configs")).toArray();

            QUrl settingsUrl(baseUrl.toString(QUrl::StripTrailingSlash) + QStringLiteral("/api/sub/settings"));
            QUrlQuery query;
            query.addQueryItem(QStringLiteral("token"), token);
            settingsUrl.setQuery(query);

            getJson(settingsUrl, [=](int settingsStatus, const QJsonObject &settingsJson) mutable {
                const QJsonObject saved = findRecord(baseUrl, token);
                account.brandName = saved.value(QStringLiteral("brandName")).toString();
                account.supportUrl = saved.value(QStringLiteral("supportUrl")).toString();
                if (settingsStatus == 200) {
                    const QJsonObject settings = settingsJson.value(QStringLiteral("data")).toObject();
                    account.brandName = flagEmoji::plainLetters(settings.value(QStringLiteral("brandName")).toString()).trimmed();
                    account.supportUrl = settings.value(QStringLiteral("supportUrl")).toString().trimmed();
                }
                if (account.brandName.isEmpty()) {
                    account.brandName = baseUrl.host();
                }
                onSuccess(account);
            });
        });
    });
}

void PanelSubscriptionController::getJson(const QUrl &url, const std::function<void(int, const QJsonObject &)> &onDone)
{
    requestJson("GET", url, {}, onDone);
}

void PanelSubscriptionController::requestJson(const QByteArray &method, const QUrl &url, const QJsonObject &body,
                                              const std::function<void(int, const QJsonObject &)> &onDone)
{
    QNetworkRequest request(url);
    request.setTransferTimeout(requestTimeoutMsecs);
    request.setHeader(QNetworkRequest::UserAgentHeader, QStringLiteral("Matelink/%1").arg(QStringLiteral(APP_VERSION)));
    setDeviceHeaders(request);

    QByteArray payload;
    if (!body.isEmpty()) {
        request.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json"));
        payload = QJsonDocument(body).toJson(QJsonDocument::Compact);
    }

    QNetworkReply *reply = m_network.sendCustomRequest(request, method, payload);
    connect(reply, &QNetworkReply::finished, this, [reply, onDone]() {
        reply->deleteLater();
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        onDone(status, QJsonDocument::fromJson(reply->readAll()).object());
    });
}

int PanelSubscriptionController::saveAccount(const PanelAccount &account, bool restoreHidden)
{
    QJsonObject record = findRecord(account.baseUrl, account.token);
    QJsonObject previousServers = record.value(QStringLiteral("servers")).toObject();
    const QJsonArray hidden = restoreHidden ? QJsonArray() : record.value(QStringLiteral("hidden")).toArray();
    QJsonObject currentServers;
    int savedCount = 0;

    m_syncing = true;
    for (const QJsonValue &value : account.configs) {
        const QJsonObject panelConfig = value.toObject();
        const QString configText = panelConfig.value(QStringLiteral("config")).toString();
        const QString key = panelConfig.value(QStringLiteral("serverId")).toString() + QLatin1Char('|')
                + panelConfig.value(QStringLiteral("protocol")).toString();
        const QString protocol = panelConfig.value(QStringLiteral("protocol")).toString();
        if (configText.isEmpty() || hidden.contains(key)
            || (protocol == QLatin1String("l2tp") && !ContainerUtils::isSupportedByCurrentPlatform(DockerContainer::Ipsec))) {
            continue;
        }

        const ImportController::ImportResult result =
                m_importController->extractConfigFromData(configText, panelConfig.value(QStringLiteral("filename")).toString());
        if (result.errorCode != ErrorCode::NoError || result.config.isEmpty()) {
            continue;
        }

        QJsonObject serverJson = result.config;
        const QString remark = panelConfig.value(QStringLiteral("remark")).toString().trimmed();
        const QString protocolName = protocol == QLatin1String("openvpn")     ? QStringLiteral("OpenVPN")
                : protocol == QLatin1String("amneziawg")                       ? QStringLiteral("AmneziaWG")
                : protocol == QLatin1String("l2tp")                            ? QStringLiteral("L2TP")
                                                                               : QStringLiteral("WireGuard");
        serverJson[configKey::description] = (remark.isEmpty() ? account.brandName : remark) + QStringLiteral(" · ") + protocolName;
        const serverConfigUtils::ConfigType kind = serverConfigUtils::configTypeFromJson(serverJson);

        const QString existingId = previousServers.value(key).toString();
        if (!existingId.isEmpty() && m_serversRepository->indexOfServerId(existingId) >= 0) {
            m_serversRepository->editServer(existingId, serverJson, kind);
            currentServers.insert(key, existingId);
            previousServers.remove(key);
        } else {
            currentServers.insert(key, m_serversRepository->addServer(QString(), serverJson, kind));
        }
        ++savedCount;
    }

    if (savedCount > 0) {
        for (auto it = previousServers.begin(); it != previousServers.end(); ++it) {
            m_serversRepository->removeServer(it.value().toString());
        }
    } else {
        currentServers = previousServers;
    }

    QStringList linkedIds;
    for (const QJsonValue &value : m_appSettingsRepository->panelSubscriptions()) {
        for (const QJsonValue &id : value.toObject().value(QStringLiteral("servers")).toObject()) {
            linkedIds.append(id.toString());
        }
    }
    for (const QJsonValue &id : std::as_const(currentServers)) {
        linkedIds.append(id.toString());
    }
    for (int i = m_serversRepository->serversCount() - 1; i >= 0; --i) {
        const QString id = m_serversRepository->serverIdAt(i);
        const QJsonObject json = m_serversRepository->serverJsonById(id).value_or(QJsonObject());
        const QString host = json.value(configKey::hostName).toString();
        if (linkedIds.contains(id) || host.isEmpty()) {
            continue;
        }
        for (const QJsonValue &linkedId : std::as_const(currentServers)) {
            const QJsonObject linked = m_serversRepository->serverJsonById(linkedId.toString()).value_or(QJsonObject());
            if (linked.value(configKey::hostName).toString() == host
                && linked.value(configKey::defaultContainer) == json.value(configKey::defaultContainer)) {
                m_serversRepository->removeServer(id);
                break;
            }
        }
    }
    m_syncing = false;
    if (savedCount == 0 && record.isEmpty()) {
        return 0;
    }

    record.insert(QStringLiteral("baseUrl"), account.baseUrl.toString(QUrl::StripTrailingSlash));
    record.insert(QStringLiteral("token"), account.token);
    record.insert(QStringLiteral("brandName"), account.brandName);
    record.insert(QStringLiteral("supportUrl"), account.supportUrl);
    record.insert(QStringLiteral("username"), account.username);
    record.insert(QStringLiteral("status"), account.status);
    record.insert(QStringLiteral("usedBytes"), static_cast<double>(account.usedBytes));
    record.insert(QStringLiteral("quotaBytes"), static_cast<double>(account.quotaBytes));
    record.insert(QStringLiteral("expiresAt"), account.expiresAt);
    record.insert(QStringLiteral("holdDays"), account.holdDays);
    record.insert(QStringLiteral("servers"), currentServers);
    record.insert(QStringLiteral("hidden"), hidden);
    record.insert(QStringLiteral("syncedAt"), QDateTime::currentDateTimeUtc().toString(Qt::ISODate));
    storeRecord(record);

    return savedCount;
}

void PanelSubscriptionController::refreshAll()
{
    const QJsonArray records = m_appSettingsRepository->panelSubscriptions();
    if (isRefreshing() || records.isEmpty()) {
        return;
    }

    m_pendingRefreshes = records.size();
    m_refreshFailed = false;
    m_lastRefresh.start();
    emit refreshStarted();
    for (const QJsonValue &value : records) {
        const QJsonObject record = value.toObject();
        requestAccount(
                QUrl(record.value(QStringLiteral("baseUrl")).toString()), record.value(QStringLiteral("token")).toString(),
                [this](const PanelAccount &account) {
                    if (!findRecord(account.baseUrl, account.token).isEmpty()) {
                        saveAccount(account);
                    }
                    finishRefresh(true);
                },
                [this](const QString &) { finishRefresh(false); });
    }
}

void PanelSubscriptionController::refreshUsage(const std::function<void(bool)> &onDone)
{
    const QJsonArray records = m_appSettingsRepository->panelSubscriptions();
    if (isRefreshing() || records.isEmpty()) {
        onDone(false);
        return;
    }
    const auto pending = std::make_shared<qsizetype>(records.size());
    const auto reached = std::make_shared<bool>(true);
    for (const QJsonValue &value : records) {
        const QUrl baseUrl(value.toObject().value(QStringLiteral("baseUrl")).toString());
        const QString token = value.toObject().value(QStringLiteral("token")).toString();
        getJson(QUrl(apiBase(baseUrl, token)), [=](int status, const QJsonObject &userJson) {
            if (status == 200 && userJson.value(QStringLiteral("data")).isObject()) {
                saveUsage(baseUrl, token, userJson.value(QStringLiteral("data")).toObject());
            } else {
                *reached = false;
            }
            if (--*pending == 0) {
                onDone(*reached);
            }
        });
    }
}

void PanelSubscriptionController::saveUsage(const QUrl &baseUrl, const QString &token, const QJsonObject &user)
{
    QJsonObject record = findRecord(baseUrl, token);
    if (record.isEmpty()) {
        return;
    }
    const PanelAccount saved = accountFromRecord(record);
    PanelAccount account = saved;
    applyUser(account, user);
    if (account.status != saved.status) {
        refreshAll();
    }
    if (account.status == saved.status && account.usedBytes == saved.usedBytes && account.quotaBytes == saved.quotaBytes
        && account.expiresAt == saved.expiresAt && account.holdDays == saved.holdDays) {
        return;
    }
    record.insert(QStringLiteral("status"), account.status);
    record.insert(QStringLiteral("usedBytes"), static_cast<double>(account.usedBytes));
    record.insert(QStringLiteral("quotaBytes"), static_cast<double>(account.quotaBytes));
    record.insert(QStringLiteral("expiresAt"), account.expiresAt);
    record.insert(QStringLiteral("holdDays"), account.holdDays);
    storeRecord(record);
}

void PanelSubscriptionController::removeAll()
{
    m_appSettingsRepository->setPanelSubscriptions({});
    for (int i = m_serversRepository->serversCount() - 1; i >= 0; --i) {
        m_serversRepository->removeServer(m_serversRepository->serverIdAt(i));
    }
#ifdef Q_OS_ANDROID
    AndroidController::instance()->resetLastServer(-1);
#endif
    emit savedAccountsChanged();
}

void PanelSubscriptionController::finishRefresh(bool success)
{
    m_refreshFailed = m_refreshFailed || !success;
    if (--m_pendingRefreshes == 0) {
        emit refreshFinished(!m_refreshFailed);
    }
}

bool PanelSubscriptionController::isRefreshing() const
{
    return m_pendingRefreshes > 0;
}

PanelServerRef PanelSubscriptionController::serverRef(const QString &serverId) const
{
    for (const QJsonValue &value : m_appSettingsRepository->panelSubscriptions()) {
        const QJsonObject record = value.toObject();
        const QJsonObject servers = record.value(QStringLiteral("servers")).toObject();
        for (auto it = servers.begin(); it != servers.end(); ++it) {
            if (it.value().toString() == serverId) {
                return { apiBase(QUrl(record.value(QStringLiteral("baseUrl")).toString()), record.value(QStringLiteral("token")).toString()),
                         it.key().section(QLatin1Char('|'), 0, 0) };
            }
        }
    }
    return {};
}

QJsonObject PanelSubscriptionController::savedLocationState(const PanelServerRef &server) const
{
    for (const QJsonValue &value : m_appSettingsRepository->panelSubscriptions()) {
        const QJsonObject record = value.toObject();
        if (apiBase(QUrl(record.value(QStringLiteral("baseUrl")).toString()), record.value(QStringLiteral("token")).toString()) == server.apiUrl) {
            return record.value(QStringLiteral("locations")).toObject().value(server.nodeId).toObject();
        }
    }
    return {};
}

void PanelSubscriptionController::saveLocationState(const PanelServerRef &server, const QJsonObject &state)
{
    QJsonArray records = m_appSettingsRepository->panelSubscriptions();
    for (int i = 0; i < records.size(); ++i) {
        QJsonObject record = records.at(i).toObject();
        if (apiBase(QUrl(record.value(QStringLiteral("baseUrl")).toString()), record.value(QStringLiteral("token")).toString()) != server.apiUrl) {
            continue;
        }
        QJsonObject locations = record.value(QStringLiteral("locations")).toObject();
        locations.insert(server.nodeId, state);
        record.insert(QStringLiteral("locations"), locations);
        records.replace(i, record);
        m_appSettingsRepository->setPanelSubscriptions(records);
        return;
    }
}

QJsonArray PanelSubscriptionController::savedRecords() const
{
    return m_appSettingsRepository->panelSubscriptions();
}

PanelAccount PanelSubscriptionController::accountFromRecord(const QJsonObject &record)
{
    PanelAccount account;
    account.token = record.value(QStringLiteral("token")).toString();
    account.brandName = flagEmoji::plainLetters(record.value(QStringLiteral("brandName")).toString());
    account.username = record.value(QStringLiteral("username")).toString();
    account.status = record.value(QStringLiteral("status")).toString();
    account.usedBytes = static_cast<qint64>(record.value(QStringLiteral("usedBytes")).toDouble());
    account.quotaBytes = static_cast<qint64>(record.value(QStringLiteral("quotaBytes")).toDouble(-1));
    account.expiresAt = record.value(QStringLiteral("expiresAt")).toString();
    account.holdDays = record.value(QStringLiteral("holdDays")).toInt();
    return account;
}

PanelAccount PanelSubscriptionController::savedAccount(const QString &serverId) const
{
    for (const QJsonValue &value : m_appSettingsRepository->panelSubscriptions()) {
        const QJsonObject record = value.toObject();
        if (record.value(QStringLiteral("servers")).toObject().toVariantMap().values().contains(QVariant(serverId))) {
            return accountFromRecord(record);
        }
    }
    return {};
}

QJsonObject PanelSubscriptionController::findRecord(const QUrl &baseUrl, const QString &token) const
{
    const QString base = baseUrl.toString(QUrl::StripTrailingSlash);
    for (const QJsonValue &value : m_appSettingsRepository->panelSubscriptions()) {
        const QJsonObject record = value.toObject();
        if (record.value(QStringLiteral("baseUrl")).toString() == base && record.value(QStringLiteral("token")).toString() == token) {
            return record;
        }
    }
    return {};
}

void PanelSubscriptionController::storeRecord(const QJsonObject &record)
{
    QJsonArray records = m_appSettingsRepository->panelSubscriptions();
    for (int i = 0; i < records.size(); ++i) {
        const QJsonObject existing = records.at(i).toObject();
        if (existing.value(QStringLiteral("baseUrl")) == record.value(QStringLiteral("baseUrl"))
            && existing.value(QStringLiteral("token")) == record.value(QStringLiteral("token"))) {
            records.replace(i, record);
            m_appSettingsRepository->setPanelSubscriptions(records);
            emit savedAccountsChanged();
            return;
        }
    }
    records.append(record);
    m_appSettingsRepository->setPanelSubscriptions(records);
    emit savedAccountsChanged();
}
