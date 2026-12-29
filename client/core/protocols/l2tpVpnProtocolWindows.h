#ifndef L2TP_VPN_PROTOCOL_WINDOWS_H
#define L2TP_VPN_PROTOCOL_WINDOWS_H

#include <QJsonObject>
#include <QString>

#include "vpnProtocol.h"

#include <windows.h>
#include <ras.h>
#include <raserror.h>

#pragma comment(lib, "rasapi32.lib")

class L2tpProtocol : public VpnProtocol
{
    Q_OBJECT

public:
    explicit L2tpProtocol(const QJsonObject &configuration, QObject *parent = nullptr);
    ~L2tpProtocol() override;

    ErrorCode start() override;
    void stop() override;

    void onRasState(RASCONNSTATE state, DWORD error);

private:
    bool createEntry() const;
    void hangUp();

    QJsonObject m_config;
    HRASCONN m_connection = nullptr;
};

#endif
