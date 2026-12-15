#include "updateNoticeUiController.h"

#include <QDesktopServices>
#include <QDir>
#include <QGuiApplication>
#include <QNetworkReply>
#include <QStandardPaths>
#include <QSysInfo>
#include <QTimer>
#include <QVersionNumber>

#include "version.h"

#ifdef Q_OS_ANDROID
    #include "platforms/android/android_controller.h"
#endif

namespace
{
    constexpr int firstCheckDelayMsecs = 5000;
    constexpr int checkIntervalMsecs = 24 * 60 * 60 * 1000;
    constexpr int requestTimeoutMsecs = 15000;
    constexpr int downloadTimeoutMsecs = 30000;
    constexpr char releasesUrl[] = "https://github.com/Mate-Panel/wg-mate-client/releases";

    QUrl releaseUrl(const QString &path)
    {
        return QUrl(QString::fromLatin1(releasesUrl) + path);
    }

    QString androidAbi()
    {
        static const QHash<QString, QString> abis = { { QStringLiteral("arm64"), QStringLiteral("arm64-v8a") },
                                                      { QStringLiteral("arm"), QStringLiteral("armeabi-v7a") },
                                                      { QStringLiteral("x86_64"), QStringLiteral("x86_64") },
                                                      { QStringLiteral("i386"), QStringLiteral("x86") } };
        return abis.value(QSysInfo::buildCpuArchitecture());
    }
}

UpdateNoticeUiController::UpdateNoticeUiController(QObject *parent) : QObject(parent)
{
    if (canInstall()) {
        QDir folder(QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + QStringLiteral("/update"));
        folder.removeRecursively();
        m_package.setFileName(folder.filePath(QStringLiteral("Matelink.apk")));
    }

    QTimer::singleShot(firstCheckDelayMsecs, this, &UpdateNoticeUiController::checkDaily);
    connect(qApp, &QGuiApplication::applicationStateChanged, this, [this](Qt::ApplicationState state) {
        if (state == Qt::ApplicationActive) {
            checkDaily();
        }
    });
}

QString UpdateNoticeUiController::version() const
{
    return m_version;
}

bool UpdateNoticeUiController::canInstall() const
{
#ifdef Q_OS_ANDROID
    return true;
#else
    return false;
#endif
}

bool UpdateNoticeUiController::isChecking() const
{
    return m_checking;
}

bool UpdateNoticeUiController::isDownloading() const
{
    return m_downloading;
}

bool UpdateNoticeUiController::isReady() const
{
    return m_ready;
}

double UpdateNoticeUiController::progress() const
{
    return m_progress;
}

void UpdateNoticeUiController::openDownloadPage() const
{
    QDesktopServices::openUrl(releaseUrl(QStringLiteral("/latest")));
}

void UpdateNoticeUiController::checkDaily()
{
    if (!m_lastCheck.isValid() || m_lastCheck.hasExpired(checkIntervalMsecs)) {
        check();
    }
}

void UpdateNoticeUiController::check()
{
    if (m_checking || m_downloading) {
        return;
    }
    m_checking = true;
    emit checkingChanged();
    m_lastCheck.start();

    QNetworkRequest request(releaseUrl(QStringLiteral("/latest")));
    request.setTransferTimeout(requestTimeoutMsecs);
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::ManualRedirectPolicy);

    QNetworkReply *reply = m_network.head(request);
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        reply->deleteLater();
        m_checking = false;
        emit checkingChanged();

        if (reply->error() != QNetworkReply::NoError) {
            m_lastCheck.invalidate();
            emit checkFinished(false);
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
            m_ready = false;
            emit readyChanged();
            emit versionChanged();
        }
        emit checkFinished(true);
    });
}

QString UpdateNoticeUiController::packageName() const
{
    return QStringLiteral("Matelink-%1-android-%2.apk").arg(m_version, androidAbi());
}

QNetworkReply *UpdateNoticeUiController::get(const QString &fileName)
{
    QNetworkRequest request(releaseUrl(QStringLiteral("/download/v%1/%2").arg(m_version, fileName)));
    request.setTransferTimeout(downloadTimeoutMsecs);
    m_download = m_network.get(request);
    return m_download;
}

void UpdateNoticeUiController::download()
{
    if (m_downloading || m_version.isEmpty()) {
        return;
    }
    m_canceled = false;
    m_downloading = true;
    m_progress = 0;
    emit progressChanged();
    emit downloadingChanged();

    QNetworkReply *reply = get(QStringLiteral("SHA256SUMS.txt"));
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        reply->deleteLater();
        QByteArray expectedHash;
        if (reply->error() == QNetworkReply::NoError) {
            const QList<QByteArray> lines = reply->readAll().split('\n');
            for (const QByteArray &line : lines) {
                const QList<QByteArray> parts = line.simplified().split(' ');
                if (parts.size() == 2 && parts.last() == packageName().toLatin1()) {
                    expectedHash = parts.first().toLower();
                }
            }
        }
        if (expectedHash.isEmpty() || m_canceled) {
            finishDownload(false);
            return;
        }
        downloadPackage(expectedHash);
    });
}

void UpdateNoticeUiController::downloadPackage(const QByteArray &expectedHash)
{
    QDir().mkpath(QFileInfo(m_package).path());
    if (!m_package.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        finishDownload(false);
        return;
    }
    m_packageHash.reset();

    QNetworkReply *reply = get(packageName());
    connect(reply, &QNetworkReply::readyRead, this, [this, reply]() {
        const QByteArray data = reply->readAll();
        m_packageHash.addData(data);
        if (m_package.write(data) != data.size()) {
            reply->abort();
        }
    });
    connect(reply, &QNetworkReply::downloadProgress, this, [this](qint64 received, qint64 total) {
        if (total > 0) {
            m_progress = static_cast<double>(received) / total;
            emit progressChanged();
        }
    });
    connect(reply, &QNetworkReply::finished, this, [this, reply, expectedHash]() {
        reply->deleteLater();
        const bool written = m_package.flush();
        m_package.close();
        finishDownload(written && reply->error() == QNetworkReply::NoError && m_packageHash.result().toHex() == expectedHash);
    });
}

void UpdateNoticeUiController::finishDownload(bool success)
{
    m_downloading = false;
    m_ready = success;
    emit downloadingChanged();
    emit readyChanged();

    if (success) {
        install();
        return;
    }
    m_package.remove();
    if (!m_canceled) {
        emit downloadFailed();
    }
}

void UpdateNoticeUiController::cancelDownload()
{
    m_canceled = true;
    if (m_download) {
        m_download->abort();
    }
}

void UpdateNoticeUiController::install() const
{
#ifdef Q_OS_ANDROID
    AndroidController::instance()->installPackage(m_package.fileName());
#endif
}
