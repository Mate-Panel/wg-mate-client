#include "l2tpVpnProtocolWindows.h"

#include <mutex>
#include <vector>

#include <QDebug>
#include <QThread>

#include "core/protocols/protocolUtils.h"
#include "core/utils/constants/configKeys.h"

namespace
{
    const wchar_t entryName[] = L"Matelink L2TP";
    std::mutex instanceMutex;
    L2tpProtocol *instance = nullptr;

    void WINAPI rasDialCallback(UINT, RASCONNSTATE state, DWORD error)
    {
        std::lock_guard<std::mutex> guard(instanceMutex);
        if (instance) {
            instance->onRasState(state, error);
        }
    }

    HRASCONN findConnection()
    {
        std::vector<RASCONNW> connections(16);
        connections[0].dwSize = sizeof(RASCONNW);
        DWORD size = static_cast<DWORD>(connections.size() * sizeof(RASCONNW));
        DWORD count = 0;
        if (RasEnumConnectionsW(connections.data(), &size, &count) != ERROR_SUCCESS) {
            return nullptr;
        }
        for (DWORD i = 0; i < count; ++i) {
            if (wcscmp(connections[i].szEntryName, entryName) == 0) {
                return connections[i].hrasconn;
            }
        }
        return nullptr;
    }
}

L2tpProtocol::L2tpProtocol(const QJsonObject &configuration, QObject *parent) : VpnProtocol(configuration, parent)
{
    m_config = configuration.value(ProtocolUtils::key_proto_config_data(Proto::Ikev2)).toObject();
    std::lock_guard<std::mutex> guard(instanceMutex);
    instance = this;
}

L2tpProtocol::~L2tpProtocol()
{
    {
        std::lock_guard<std::mutex> guard(instanceMutex);
        instance = nullptr;
    }
    hangUp();
}

ErrorCode L2tpProtocol::start()
{
    setConnectionState(Vpn::ConnectionState::Connecting);

    m_connection = findConnection();
    hangUp();
    RasDeleteEntryW(nullptr, entryName);
    if (!createEntry()) {
        qWarning() << "L2TP: could not create the Windows VPN entry";
        setLastError(ErrorCode::InternalError);
        return ErrorCode::InternalError;
    }

    RASDIALPARAMSW params {};
    params.dwSize = sizeof(params);
    wcsncpy_s(params.szEntryName, entryName, _TRUNCATE);
    wcsncpy_s(params.szUserName, m_config.value(configKey::userName).toString().toStdWString().c_str(), _TRUNCATE);
    wcsncpy_s(params.szPassword, m_config.value(configKey::password).toString().toStdWString().c_str(), _TRUNCATE);

    const DWORD result = RasDialW(nullptr, nullptr, &params, 0, reinterpret_cast<LPVOID>(&rasDialCallback), &m_connection);
    SecureZeroMemory(params.szPassword, sizeof(params.szPassword));
    if (result != ERROR_SUCCESS) {
        qWarning() << "L2TP: dial failed" << result;
        hangUp();
        setLastError(ErrorCode::InternalError);
        return ErrorCode::InternalError;
    }
    return ErrorCode::NoError;
}

void L2tpProtocol::stop()
{
    setConnectionState(Vpn::ConnectionState::Disconnecting);
    hangUp();
    setConnectionState(Vpn::ConnectionState::Disconnected);
}

void L2tpProtocol::onRasState(RASCONNSTATE state, DWORD error)
{
    if (error != ERROR_SUCCESS) {
        qWarning() << "L2TP: connection failed with Windows error" << error;
        setLastError(ErrorCode::InternalError);
        setConnectionState(Vpn::ConnectionState::Error);
        return;
    }
    if (state == RASCS_Connected) {
        setConnectionState(Vpn::ConnectionState::Connected);
    } else if (state == RASCS_Disconnected) {
        setConnectionState(Vpn::ConnectionState::Disconnected);
    }
}

bool L2tpProtocol::createEntry() const
{
    DWORD size = 0;
    RasGetEntryPropertiesW(nullptr, L"", nullptr, &size, nullptr, nullptr);
    std::vector<BYTE> buffer(qMax<size_t>(size, sizeof(RASENTRYW)), 0);
    auto *entry = reinterpret_cast<LPRASENTRYW>(buffer.data());
    entry->dwSize = sizeof(RASENTRYW);
    entry->dwType = RASET_Vpn;
    entry->dwfNetProtocols = RASNP_Ip;
    entry->dwFramingProtocol = RASFP_Ppp;
    entry->dwEncryptionType = ET_Require;
    entry->dwVpnStrategy = VS_L2tpOnly;
    entry->dwfOptions = RASEO_RemoteDefaultGateway | RASEO_RequireMsCHAP2 | RASEO_RequireDataEncryption;
    entry->dwfOptions2 = RASEO2_UsePreSharedKey | RASEO2_DontNegotiateMultilink;
    wcsncpy_s(entry->szDeviceType, RASDT_Vpn, _TRUNCATE);
    wcsncpy_s(entry->szLocalPhoneNumber, m_config.value(configKey::hostName).toString().toStdWString().c_str(), _TRUNCATE);
    if (RasSetEntryPropertiesW(nullptr, entryName, entry, entry->dwSize, nullptr, 0) != ERROR_SUCCESS) {
        return false;
    }

    RASCREDENTIALSW credentials {};
    credentials.dwSize = sizeof(credentials);
    credentials.dwMask = RASCM_PreSharedKey;
    wcsncpy_s(credentials.szPassword, m_config.value(configKey::pskKey).toString().toStdWString().c_str(), _TRUNCATE);
    const bool saved = RasSetCredentialsW(nullptr, entryName, &credentials, FALSE) == ERROR_SUCCESS;
    SecureZeroMemory(credentials.szPassword, sizeof(credentials.szPassword));
    return saved;
}

void L2tpProtocol::hangUp()
{
    if (!m_connection) {
        return;
    }
    RasHangUpW(m_connection);
    RASCONNSTATUSW status {};
    status.dwSize = sizeof(status);
    for (int i = 0; i < 30 && RasGetConnectStatusW(m_connection, &status) != ERROR_INVALID_HANDLE; ++i) {
        QThread::msleep(100);
    }
    m_connection = nullptr;
}
