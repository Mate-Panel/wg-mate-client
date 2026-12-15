#ifndef UPDATENOTICEUICONTROLLER_H
#define UPDATENOTICEUICONTROLLER_H

#include <QCryptographicHash>
#include <QElapsedTimer>
#include <QFile>
#include <QNetworkAccessManager>
#include <QObject>
#include <QPointer>

class QNetworkReply;

class UpdateNoticeUiController : public QObject
{
    Q_OBJECT

    Q_PROPERTY(QString version READ version NOTIFY versionChanged)
    Q_PROPERTY(bool canInstall READ canInstall CONSTANT)
    Q_PROPERTY(bool checking READ isChecking NOTIFY checkingChanged)
    Q_PROPERTY(bool downloading READ isDownloading NOTIFY downloadingChanged)
    Q_PROPERTY(bool ready READ isReady NOTIFY readyChanged)
    Q_PROPERTY(double progress READ progress NOTIFY progressChanged)

public:
    explicit UpdateNoticeUiController(QObject *parent = nullptr);

    QString version() const;
    bool canInstall() const;
    bool isChecking() const;
    bool isDownloading() const;
    bool isReady() const;
    double progress() const;

public slots:
    void check();
    void download();
    void cancelDownload();
    void install() const;
    void openDownloadPage() const;

signals:
    void versionChanged();
    void checkingChanged();
    void downloadingChanged();
    void readyChanged();
    void progressChanged();
    void checkFinished(bool success);
    void downloadFailed();

private:
    void checkDaily();
    void downloadPackage(const QByteArray &expectedHash);
    void finishDownload(bool success);
    QNetworkReply *get(const QString &fileName);
    QString packageName() const;

    QNetworkAccessManager m_network;
    QElapsedTimer m_lastCheck;
    QString m_version;
    QPointer<QNetworkReply> m_download;
    QFile m_package;
    QCryptographicHash m_packageHash { QCryptographicHash::Sha256 };
    double m_progress = 0;
    bool m_checking = false;
    bool m_downloading = false;
    bool m_ready = false;
    bool m_canceled = false;
};

#endif // UPDATENOTICEUICONTROLLER_H
