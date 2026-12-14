#include "panelLoginUiController.h"

#include <QCalendar>
#include <QDateTime>
#include <QGuiApplication>
#include <QLocale>

namespace
{
    QLocale displayLocale()
    {
        return QGuiApplication::layoutDirection() == Qt::RightToLeft ? QLocale(QLocale::Persian) : QLocale(QLocale::English);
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
}

bool PanelLoginUiController::isBusy() const
{
    return m_busy;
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

QString PanelLoginUiController::usageText() const
{
    const QLocale locale = displayLocale();
    const QString used = locale.formattedDataSize(m_account.usedBytes, 1, QLocale::DataSizeTraditionalFormat);
    if (m_account.quotaBytes < 0) {
        return tr("%1 used · unlimited").arg(used);
    }
    const QString quota = locale.formattedDataSize(m_account.quotaBytes, 1, QLocale::DataSizeTraditionalFormat);
    return tr("%1 of %2 used").arg(used, quota);
}

QString PanelLoginUiController::expiryText() const
{
    if (m_account.expiresAt.isEmpty()) {
        return tr("No expiry date");
    }
    const QDate date = QDateTime::fromString(m_account.expiresAt, Qt::ISODate).toLocalTime().date();
    if (!date.isValid()) {
        return m_account.expiresAt;
    }
    const QLocale locale = displayLocale();
    const QCalendar calendar = locale.language() == QLocale::Persian ? QCalendar(QCalendar::System::Jalali) : QCalendar();
    return locale.toString(date, QStringLiteral("d MMMM yyyy"), calendar);
}

int PanelLoginUiController::configCount() const
{
    return static_cast<int>(m_account.configs.size());
}

bool PanelLoginUiController::isPanelLink(const QString &text) const
{
    QUrl baseUrl;
    QString token;
    return PanelSubscriptionController::parseLink(text, baseUrl, token);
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
