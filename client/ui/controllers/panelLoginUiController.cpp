#include "panelLoginUiController.h"

#include <QCalendar>
#include <QDateTime>
#include <QGuiApplication>
#include <QLocale>

#include "core/utils/flagEmoji.h"

namespace
{
    QLocale displayLocale()
    {
        return QGuiApplication::layoutDirection() == Qt::RightToLeft ? QLocale(QLocale::Persian) : QLocale(QLocale::English);
    }

    QString latinDigits(QString text)
    {
        for (QChar &ch : text) {
            if (ch >= QChar(0x06F0) && ch <= QChar(0x06F9)) {
                ch = QChar(u'0' + (ch.unicode() - 0x06F0));
            }
        }
        return text;
    }

    QString sizeText(qint64 bytes)
    {
        if (bytes < 0) {
            return QString();
        }
        const QLocale locale(QLocale::English);
        QString text = locale.formattedDataSize(bytes, 1, QLocale::DataSizeTraditionalFormat);
        text.replace(QStringLiteral(".0 "), QStringLiteral(" "));
        if (displayLocale().language() == QLocale::Persian) {
            text.replace(QStringLiteral("KB"), QStringLiteral("کیلوبایت"));
            text.replace(QStringLiteral("MB"), QStringLiteral("مگابایت"));
            text.replace(QStringLiteral("GB"), QStringLiteral("گیگابایت"));
            text.replace(QStringLiteral("TB"), QStringLiteral("ترابایت"));
        }
        return text;
    }

    int usagePercentOf(const PanelAccount &account)
    {
        if (account.quotaBytes <= 0) {
            return -1;
        }
        return static_cast<int>(qBound(qint64(0), account.usedBytes * 100 / account.quotaBytes, qint64(100)));
    }

    int daysLeftOf(const PanelAccount &account)
    {
        if (account.holdDays > 0) {
            return account.holdDays;
        }
        const QDateTime expiresAt = QDateTime::fromString(account.expiresAt, Qt::ISODate);
        if (!expiresAt.isValid()) {
            return -1;
        }
        return static_cast<int>(qMax<qint64>(0, QDate::currentDate().daysTo(expiresAt.toLocalTime().date())));
    }

    QString remainingTextOf(const PanelAccount &account)
    {
        return account.quotaBytes < 0 ? QString() : sizeText(qMax<qint64>(0, account.quotaBytes - account.usedBytes));
    }

    QString dateText(const QDate &date, const QString &format)
    {
        const QLocale locale = displayLocale();
        const QCalendar calendar = locale.language() == QLocale::Persian ? QCalendar(QCalendar::System::Jalali) : QCalendar();
        return latinDigits(locale.toString(date, format, calendar));
    }

    QString expiryTextOf(const PanelAccount &account)
    {
        if (account.holdDays > 0) {
            return PanelLoginUiController::tr("From the first connection");
        }
        if (account.expiresAt.isEmpty()) {
            return PanelLoginUiController::tr("No expiry date");
        }
        const QDate date = QDateTime::fromString(account.expiresAt, Qt::ISODate).toLocalTime().date();
        return date.isValid() ? dateText(date, QStringLiteral("d MMMM yyyy")) : account.expiresAt;
    }

    QString shortExpiryTextOf(const PanelAccount &account)
    {
        const QDate date = QDateTime::fromString(account.expiresAt, Qt::ISODate).toLocalTime().date();
        return date.isValid() ? dateText(date, QStringLiteral("d MMMM")) : QString();
    }

    QString syncedTextOf(const QDateTime &syncedAt)
    {
        if (!syncedAt.isValid()) {
            return QString();
        }
        const QDateTime local = syncedAt.toLocalTime();
        return dateText(local.date(), QStringLiteral("d MMMM")) + QStringLiteral(" · ")
                + local.time().toString(QStringLiteral("HH:mm"));
    }
}

PanelLoginUiController::PanelLoginUiController(PanelSubscriptionController *panelSubscriptionController, QObject *parent)
    : QObject(parent), m_panelSubscriptionController(panelSubscriptionController)
{
    connect(m_panelSubscriptionController, &PanelSubscriptionController::accountFetched, this, [this](const PanelAccount &account) {
        m_account = account;
        m_hasAccount = true;
        setBusy(false);
        emit accountChanged();
    });
    connect(m_panelSubscriptionController, &PanelSubscriptionController::accountFetchFailed, this, [this](const QString &message) {
        setBusy(false);
        emit errorOccurred(message);
    });
    connect(m_panelSubscriptionController, &PanelSubscriptionController::savedAccountsChanged, this,
            &PanelLoginUiController::savedSubscriptionsChanged);
    connect(m_panelSubscriptionController, &PanelSubscriptionController::refreshStarted, this, &PanelLoginUiController::syncingChanged);
    connect(m_panelSubscriptionController, &PanelSubscriptionController::refreshFinished, this, [this](bool success) {
        emit syncingChanged();
        if (m_manualSync) {
            m_manualSync = false;
            emit syncFinished(success);
        }
    });
}

bool PanelLoginUiController::isBusy() const
{
    return m_busy;
}

bool PanelLoginUiController::isSyncing() const
{
    return m_panelSubscriptionController->isRefreshing();
}

QString PanelLoginUiController::link() const
{
    return m_link;
}

bool PanelLoginUiController::hasAccount() const
{
    return m_hasAccount;
}

QString PanelLoginUiController::brandName() const
{
    return m_account.brandName;
}

QString PanelLoginUiController::username() const
{
    return m_account.username;
}

QString PanelLoginUiController::status() const
{
    return m_account.status;
}

QString PanelLoginUiController::usedText() const
{
    return sizeText(m_account.usedBytes);
}

QString PanelLoginUiController::quotaText() const
{
    return sizeText(m_account.quotaBytes);
}

QString PanelLoginUiController::remainingText() const
{
    return remainingTextOf(m_account);
}

int PanelLoginUiController::usagePercent() const
{
    return usagePercentOf(m_account);
}

QString PanelLoginUiController::expiryText() const
{
    return expiryTextOf(m_account);
}

int PanelLoginUiController::daysLeft() const
{
    return daysLeftOf(m_account);
}

QVariantList PanelLoginUiController::connections() const
{
    QVariantList list;
    for (const QJsonValue &value : m_account.configs) {
        const QJsonObject config = value.toObject();
        list.append(QVariantMap { { QStringLiteral("name"), flagEmoji::withoutFlags(config.value(QStringLiteral("remark")).toString()) },
                                  { QStringLiteral("protocol"), config.value(QStringLiteral("protocol")).toString() } });
    }
    return list;
}

bool PanelLoginUiController::isPanelLink(const QString &text) const
{
    QUrl baseUrl;
    QString token;
    return PanelSubscriptionController::parseLink(text, baseUrl, token);
}

void PanelLoginUiController::openLink(const QString &text)
{
    QUrl baseUrl;
    QString token;
    if (PanelSubscriptionController::parseLink(text, baseUrl, token)) {
        emit linkOpened(baseUrl.toString(QUrl::StripTrailingSlash) + QStringLiteral("/sub/") + token,
                        !m_panelSubscriptionController->findRecord(baseUrl, token).isEmpty());
    }
}

QString PanelLoginUiController::endedText(const QString &serverId) const
{
    const QString status = m_panelSubscriptionController->savedAccount(serverId).status;
    if (status == QLatin1String("dataEnded")) {
        return tr("Your subscription is out of data. Message your seller to renew it.");
    }
    if (status == QLatin1String("expired")) {
        return tr("Your subscription time is up. Message your seller to renew it.");
    }
    if (status == QLatin1String("disabled")) {
        return tr("Your subscription is disabled. Message your seller to find out why.");
    }
    return {};
}

QVariantMap PanelLoginUiController::savedSubscription(const QString &serverId) const
{
    const PanelAccount account = m_panelSubscriptionController->savedAccount(serverId);
    if (account.token.isEmpty()) {
        return {};
    }
    return { { QStringLiteral("brandName"), account.brandName },
             { QStringLiteral("status"), account.status },
             { QStringLiteral("usedText"), sizeText(account.usedBytes) },
             { QStringLiteral("quotaText"), sizeText(account.quotaBytes) },
             { QStringLiteral("remainingText"), remainingTextOf(account) },
             { QStringLiteral("usagePercent"), usagePercentOf(account) },
             { QStringLiteral("expiryText"), shortExpiryTextOf(account) },
             { QStringLiteral("holdDays"), account.holdDays },
             { QStringLiteral("daysLeft"), daysLeftOf(account) } };
}

QVariantList PanelLoginUiController::savedSubscriptions() const
{
    QVariantList list;
    for (const QJsonValue &value : m_panelSubscriptionController->savedRecords()) {
        const QJsonObject record = value.toObject();
        const QDateTime syncedAt = QDateTime::fromString(record.value(QStringLiteral("syncedAt")).toString(), Qt::ISODate);
        const QVariantMap servers = record.value(QStringLiteral("servers")).toObject().toVariantMap();
        QStringList nodeIds;
        for (const QString &key : servers.keys()) {
            nodeIds.append(key.section(QLatin1Char('|'), 0, 0));
        }
        const PanelAccount account = PanelSubscriptionController::accountFromRecord(record);
        list.append(QVariantMap {
                { QStringLiteral("brandName"), account.brandName },
                { QStringLiteral("username"), account.username },
                { QStringLiteral("status"), account.status },
                { QStringLiteral("usedText"), sizeText(account.usedBytes) },
                { QStringLiteral("quotaText"), sizeText(account.quotaBytes) },
                { QStringLiteral("remainingText"), remainingTextOf(account) },
                { QStringLiteral("usagePercent"), usagePercentOf(account) },
                { QStringLiteral("expiryText"), expiryTextOf(account) },
                { QStringLiteral("daysLeft"), daysLeftOf(account) },
                { QStringLiteral("syncedAt"), static_cast<double>(syncedAt.toMSecsSinceEpoch()) },
                { QStringLiteral("syncedText"), syncedTextOf(syncedAt) },
                { QStringLiteral("nodeIds"), nodeIds },
                { QStringLiteral("serversText"), QString::number(servers.size()) },
                { QStringLiteral("serverIds"), servers.values() } });
    }
    return list;
}

void PanelLoginUiController::sync()
{
    m_panelSubscriptionController->refreshAll();
    m_manualSync = isSyncing();
}

void PanelLoginUiController::logout()
{
    m_panelSubscriptionController->removeAll();
    reset();
}

void PanelLoginUiController::fetch(const QString &link)
{
    reset();
    m_link = link.trimmed();
    setBusy(true);
    m_panelSubscriptionController->fetchAccount(link);
}

void PanelLoginUiController::confirm()
{
    if (!m_hasAccount) {
        return;
    }
    const int count = m_panelSubscriptionController->saveAccount(m_account, true);
    if (count == 0) {
        emit errorOccurred(tr("This subscription has no supported connections."));
        return;
    }
    emit imported(count);
    reset();
}

void PanelLoginUiController::reset()
{
    m_account = PanelAccount();
    m_hasAccount = false;
    emit accountChanged();
}

void PanelLoginUiController::setBusy(bool busy)
{
    if (m_busy == busy) {
        return;
    }
    m_busy = busy;
    emit busyChanged();
}
