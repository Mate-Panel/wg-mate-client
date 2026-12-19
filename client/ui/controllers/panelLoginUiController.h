#ifndef PANELLOGINUICONTROLLER_H
#define PANELLOGINUICONTROLLER_H

#include <QObject>
#include <QVariant>

#include "core/controllers/panel/panelSubscriptionController.h"

class PanelLoginUiController : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool busy READ isBusy NOTIFY busyChanged)
    Q_PROPERTY(bool syncing READ isSyncing NOTIFY syncingChanged)
    Q_PROPERTY(QString link READ link NOTIFY busyChanged)
    Q_PROPERTY(bool hasAccount READ hasAccount NOTIFY accountChanged)
    Q_PROPERTY(QString brandName READ brandName NOTIFY accountChanged)
    Q_PROPERTY(QString username READ username NOTIFY accountChanged)
    Q_PROPERTY(QString status READ status NOTIFY accountChanged)
    Q_PROPERTY(QString usedText READ usedText NOTIFY accountChanged)
    Q_PROPERTY(QString quotaText READ quotaText NOTIFY accountChanged)
    Q_PROPERTY(QString remainingText READ remainingText NOTIFY accountChanged)
    Q_PROPERTY(int usagePercent READ usagePercent NOTIFY accountChanged)
    Q_PROPERTY(QString expiryText READ expiryText NOTIFY accountChanged)
    Q_PROPERTY(int daysLeft READ daysLeft NOTIFY accountChanged)
    Q_PROPERTY(QVariantList connections READ connections NOTIFY accountChanged)

public:
    explicit PanelLoginUiController(PanelSubscriptionController *panelSubscriptionController, QObject *parent = nullptr);

    bool isBusy() const;
    bool isSyncing() const;
    QString link() const;
    bool hasAccount() const;
    QString brandName() const;
    QString username() const;
    QString status() const;
    QString usedText() const;
    QString quotaText() const;
    QString remainingText() const;
    int usagePercent() const;
    QString expiryText() const;
    int daysLeft() const;
    QVariantList connections() const;

public slots:
    bool isPanelLink(const QString &text) const;
    void openLink(const QString &text);
    QString endedText(const QString &serverId) const;
    QVariantMap savedSubscription(const QString &serverId) const;
    QVariantList savedSubscriptions() const;
    void sync();
    void logout();
    void fetch(const QString &link);
    void confirm();
    void reset();

signals:
    void busyChanged();
    void accountChanged();
    void savedSubscriptionsChanged();
    void syncingChanged();
    void syncFinished(bool success);
    void errorOccurred(const QString &message);
    void imported(int count);
    void linkOpened(const QString &link, bool isCurrentAccount);

private:
    void setBusy(bool busy);

    PanelSubscriptionController *m_panelSubscriptionController;
    PanelAccount m_account;
    QString m_link;
    bool m_hasAccount = false;
    bool m_busy = false;
    bool m_manualSync = false;
};

#endif // PANELLOGINUICONTROLLER_H
