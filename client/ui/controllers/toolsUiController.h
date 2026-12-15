#ifndef TOOLSUICONTROLLER_H
#define TOOLSUICONTROLLER_H

#include <QObject>
#include <QStringList>

class ToolsUiController : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool lanSharing READ lanSharing WRITE setLanSharing NOTIFY changed)
    Q_PROPERTY(QStringList lanAddresses READ lanAddresses NOTIFY changed)
    Q_PROPERTY(int lanPort READ lanPort CONSTANT)

public:
    explicit ToolsUiController(QObject *parent = nullptr);

    bool lanSharing() const;
    void setLanSharing(bool enabled);
    QStringList lanAddresses() const;
    int lanPort() const;

public slots:
    void refresh();
    bool canAddTile() const;
    void addTile() const;

signals:
    void changed();

private:
    bool m_lanSharing = false;
    QStringList m_lanAddresses;
};

#endif // TOOLSUICONTROLLER_H
