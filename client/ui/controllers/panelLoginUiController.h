#ifndef PANELLOGINUICONTROLLER_H
#define PANELLOGINUICONTROLLER_H

#include <QObject>

#include "core/controllers/panel/panelSubscriptionController.h"

class PanelLoginUiController : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool busy READ isBusy NOTIFY busyChanged)
    Q_PROPERTY(QString link READ link NOTIFY busyChanged)
    Q_PROPERTY(bool hasAccount READ hasAccount NOTIFY accountChanged)
    Q_PROPERTY(QString brandName READ brandName NOTIFY accountChanged)
    Q_PROPERTY(QString username READ username NOTIFY accountChanged)
    Q_PROPERTY(QString usageText READ usageText NOTIFY accountChanged)
    Q_PROPERTY(QString expiryText READ expiryText NOTIFY accountChanged)
    Q_PROPERTY(int configCount READ configCount NOTIFY accountChanged)

public:
    explicit PanelLoginUiController(PanelSubscriptionController *panelSubscriptionController, QObject *parent = nullptr);

    bool isBusy() const;
    QString link() const;
    bool hasAccount() const;
    QString brandName() const;
    QString username() const;
    QString usageText() const;
    QString expiryText() const;
    int configCount() const;

public slots:
    bool isPanelLink(const QString &text) const;
    void fetch(const QString &link);
    void confirm();
    void reset();

signals:
    void busyChanged();
    void accountChanged();
    void errorOccurred(const QString &message);
    void imported(int count);

private:
    void setBusy(bool busy);

    PanelSubscriptionController *m_panelSubscriptionController;
    PanelAccount m_account;
    QString m_link;
    bool m_hasAccount = false;
    bool m_busy = false;
};

#endif // PANELLOGINUICONTROLLER_H
