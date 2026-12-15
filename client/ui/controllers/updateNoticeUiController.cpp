#include "updateNoticeUiController.h"

#include <QDesktopServices>
#include <QGuiApplication>
#include <QNetworkReply>
#include <QTimer>
#include <QVersionNumber>

#include "version.h"

namespace
{
    constexpr int firstCheckDelayMsecs = 5000;
    constexpr int checkIntervalMsecs = 24 * 60 * 60 * 1000;
    constexpr int requestTimeoutMsecs = 15000;
    constexpr char latestReleaseUrl[] = "https://github.com/Mate-Panel/wg-mate-client/releases/latest";
}

UpdateNoticeUiController::UpdateNoticeUiController(QObject *parent) : QObject(parent)
{
    QTimer::singleShot(firstCheckDelayMsecs, this, &UpdateNoticeUiController::check);
    connect(qApp, &QGuiApplication::applicationStateChanged, this, [this](Qt::ApplicationState state) {
        if (state == Qt::ApplicationActive) {
            check();
        }
    });
}

QString UpdateNoticeUiController::version() const
{
    return m_version;
}

void UpdateNoticeUiController::openDownloadPage() const
{
    QDesktopServices::openUrl(QUrl(QString::fromLatin1(latestReleaseUrl)));
}

void UpdateNoticeUiController::check()
{
    if (m_lastCheck.isValid() && !m_lastCheck.hasExpired(checkIntervalMsecs)) {
        return;
    }
    m_lastCheck.start();

    QNetworkRequest request(QUrl(QString::fromLatin1(latestReleaseUrl)));
    request.setTransferTimeout(requestTimeoutMsecs);
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::ManualRedirectPolicy);

    QNetworkReply *reply = m_network.head(request);
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        reply->deleteLater();
        if (reply->error() != QNetworkReply::NoError) {
            m_lastCheck.invalidate();
            return;
        }
        const QString path = reply->attribute(QNetworkRequest::RedirectionTargetAttribute).toUrl().path();
        QString tag = path.section(QStringLiteral("/releases/tag/"), 1);
        if (tag.startsWith(QLatin1Char('v'))) {
            tag.remove(0, 1);
        }
        const QVersionNumber latest = QVersionNumber::fromString(tag);
        const QVersionNumber current = QVersionNumber::fromString(QStringLiteral(APP_VERSION));
        if (latest > current && latest.toString() != m_version) {
            m_version = latest.toString();
            emit versionChanged();
        }
    });
}
