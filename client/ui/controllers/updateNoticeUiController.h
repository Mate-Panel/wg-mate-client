#ifndef UPDATENOTICEUICONTROLLER_H
#define UPDATENOTICEUICONTROLLER_H

#include <QElapsedTimer>
#include <QNetworkAccessManager>
#include <QObject>

class UpdateNoticeUiController : public QObject
{
    Q_OBJECT

    Q_PROPERTY(QString version READ version NOTIFY versionChanged)

public:
    explicit UpdateNoticeUiController(QObject *parent = nullptr);

    QString version() const;

public slots:
    void openDownloadPage() const;

signals:
    void versionChanged();

private:
    void check();

    QNetworkAccessManager m_network;
    QElapsedTimer m_lastCheck;
    QString m_version;
};

#endif // UPDATENOTICEUICONTROLLER_H
