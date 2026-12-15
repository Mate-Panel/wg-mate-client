#include "updateNoticeUiController.h"

#include <QDesktopServices>
#include <QDir>
#include <QGuiApplication>
#include <QNetworkReply>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QSysInfo>
#include <QTimer>
#include <QVersionNumber>

#include "core/repositories/secureAppSettingsRepository.h"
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

    QString packageName(const QString &version)
    {
        return QStringLiteral("Matelink-%1-android-%2.apk").arg(version, androidAbi());
    }

    QByteArray packageHash(const QByteArray &checksums, const QString &version)
    {
        for (const QByteArray &line : checksums.split('\n')) {
            const QList<QByteArray> parts = line.simplified().split(' ');
            if (parts.size() == 2 && parts.last() == packageName(version).toLatin1()) {
                return parts.first().toLower();
            }
        }
        return {};
    }
}

UpdateNoticeUiController::UpdateNoticeUiController(SecureAppSettingsRepository *appSettingsRepository, QObject *parent)
    : QObject(parent), m_appSettingsRepository(appSettingsRepository)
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

bool UpdateNoticeUiController::testVersions() const
{
    return m_appSettingsRepository->isTestUpdatesEnabled();
}

void UpdateNoticeUiController::setTestVersions(bool enabled)
{
    if (m_checking || m_downloading || enabled == testVersions()) {
        return;
    }
    m_appSettingsRepository->setTestUpdatesEnabled(enabled);
    emit testVersionsChanged();
    check();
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
    QDesktopServices::openUrl(releaseUrl(QStringLiteral("/tag/v") + m_version));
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

    if (testVersions()) {
        findTestVersion();
    } else {
        findFinalVersion();
    }
}

void UpdateNoticeUiController::findFinalVersion()
{
    QNetworkRequest request(releaseUrl(QStringLiteral("/latest")));
    request.setTransferTimeout(requestTimeoutMsecs);
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::ManualRedirectPolicy);

    QNetworkReply *reply = m_network.head(request);
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        reply->deleteLater();
        const QString path = reply->attribute(QNetworkRequest::RedirectionTargetAttribute).toUrl().path();
        finishCheck(reply->error() == QNetworkReply::NoError, QVersionNumber::fromString(path.section(QStringLiteral("/releases/tag/v"), 1)));
    });
}

void UpdateNoticeUiController::findTestVersion()
{
    QNetworkRequest request(releaseUrl(QStringLiteral(".atom")));
    request.setTransferTimeout(requestTimeoutMsecs);

    QNetworkReply *reply = m_network.get(request);
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        reply->deleteLater();
        if (reply->error() != QNetworkReply::NoError) {
            finishCheck(false, {});
            return;
        }
        static const QRegularExpression tagLink(QStringLiteral("/releases/tag/v([0-9.]+)\""));
        QVersionNumber latest;
        auto links = tagLink.globalMatch(QString::fromUtf8(reply->readAll()));
        while (links.hasNext()) {
            latest = qMax(latest, QVersionNumber::fromString(links.next().captured(1)));
        }
        checkPackage(latest);
    });
}

void UpdateNoticeUiController::checkPackage(const QVersionNumber &latest)
{
    if (!canInstall() || latest <= QVersionNumber::fromString(QStringLiteral(APP_VERSION))) {
        finishCheck(true, latest);
        return;
    }
    QNetworkReply *reply = get(latest.toString(), QStringLiteral("SHA256SUMS.txt"));
    connect(reply, &QNetworkReply::finished, this, [this, reply, latest]() {
        reply->deleteLater();
        const bool isPublished = reply->error() == QNetworkReply::NoError && !packageHash(reply->readAll(), latest.toString()).isEmpty();
        const bool isReachable = isPublished || reply->error() == QNetworkReply::NoError || reply->error() == QNetworkReply::ContentNotFoundError;
        finishCheck(isReachable, isPublished ? latest : QVersionNumber());
    });
}

void UpdateNoticeUiController::finishCheck(bool success, const QVersionNumber &latest)
{
    m_checking = false;
    emit checkingChanged();
    if (!success) {
        m_lastCheck.invalidate();
        emit checkFinished(false);
        return;
    }
    const QString version = latest > QVersionNumber::fromString(QStringLiteral(APP_VERSION)) ? latest.toString() : QString();
    if (version != m_version) {
        m_version = version;
        m_ready = false;
        emit readyChanged();
        emit versionChanged();
    }
    emit checkFinished(true);
}

QNetworkReply *UpdateNoticeUiController::get(const QString &version, const QString &fileName)
{
    QNetworkRequest request(releaseUrl(QStringLiteral("/download/v%1/%2").arg(version, fileName)));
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

    QNetworkReply *reply = get(m_version, QStringLiteral("SHA256SUMS.txt"));
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        reply->deleteLater();
        const QByteArray expectedHash = reply->error() == QNetworkReply::NoError ? packageHash(reply->readAll(), m_version) : QByteArray();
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

    QNetworkReply *reply = get(m_version, packageName(m_version));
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
