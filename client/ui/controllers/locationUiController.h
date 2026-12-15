#ifndef LOCATIONUICONTROLLER_H
#define LOCATIONUICONTROLLER_H

#include <QHash>
#include <QJsonObject>
#include <QObject>
#include <QVariant>

#include "core/controllers/panel/panelSubscriptionController.h"

class ServersController;

class LocationUiController : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool available READ isAvailable NOTIFY locationsChanged)
    Q_PROPERTY(QVariantList locations READ locations NOTIFY locationsChanged)
    Q_PROPERTY(QVariantMap current READ current NOTIFY locationsChanged)
    Q_PROPERTY(QString currentId READ currentId NOTIFY locationsChanged)
    Q_PROPERTY(QString pendingId MEMBER m_pendingId NOTIFY pendingChanged)
    Q_PROPERTY(bool pending MEMBER m_pending NOTIFY pendingChanged)

public:
    LocationUiController(PanelSubscriptionController *panelSubscriptionController, ServersController *serversController,
                         QObject *parent = nullptr);

    bool isAvailable() const;
    QVariantList locations() const;
    QVariantMap current() const;
    QString currentId() const;

public slots:
    void load();
    void refresh();
    void select(const QString &locationId);

signals:
    void locationsChanged();
    void pendingChanged();
    void selected();
    void errorOccurred(const QString &message);

private:
    QVariantMap describe(const QString &id, const QString &name, const QString &locationCode) const;
    void applyState(const QJsonObject &state);
    void refreshPings();
    void setPending(bool pending, const QString &locationId = QString());

    PanelSubscriptionController *m_panelSubscriptionController;
    ServersController *m_serversController;
    PanelServerRef m_server;
    QJsonObject m_state;
    QHash<QString, int> m_pings;
    QString m_pendingId;
    bool m_pending = false;
};

#endif // LOCATIONUICONTROLLER_H
