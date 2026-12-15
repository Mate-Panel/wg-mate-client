#ifndef IMPORTUICONTROLLER_H
#define IMPORTUICONTROLLER_H

#include <QObject>

#include "core/controllers/selfhosted/importController.h"

class ImportUiController : public QObject
{
    Q_OBJECT

public:
    explicit ImportUiController(ImportController* importController, QObject *parent = nullptr);

public slots:
    void importConfig();
    bool extractConfigFromData(QString data);

#if defined Q_OS_ANDROID || defined Q_OS_IOS
    void startDecodingQr();
    bool parseQrCodeChunk(const QString &code);

    double getQrCodeScanProgressBarValue();
    QString getQrCodeScanProgressString();
#endif

#if defined Q_OS_ANDROID
    static bool decodeQrCode(const QString &code);
#endif

signals:
    void importFinished();
    void importErrorOccurred(ErrorCode errorCode, bool goToPageHome);
    void qrDecodingFinished();
    void panelLinkScanned(const QString &link);
    void restoreAppConfig(const QByteArray &data);

private:
#if defined Q_OS_ANDROID || defined Q_OS_IOS
    void stopDecodingQr();
#endif

    ImportController* m_importController;

    QJsonObject m_config;

#if defined Q_OS_ANDROID
    static ImportUiController* mInstance;
#endif
};

#endif // IMPORTUICONTROLLER_H
