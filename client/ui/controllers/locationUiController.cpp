#include "locationUiController.h"

#include <QGuiApplication>
#include <QJsonArray>
#include <QLocale>

#include "core/controllers/serversController.h"
#include "core/utils/flagEmoji.h"

namespace
{
    constexpr int unreachablePing = -1;

    const QHash<QString, QString> &persianCountryNames()
    {
        static const QHash<QString, QString> names = {
            { "AE", "امارات" },        { "AL", "آلبانی" },       { "AM", "ارمنستان" },      { "AR", "آرژانتین" },     { "AT", "اتریش" },
            { "AU", "استرالیا" },      { "AZ", "آذربایجان" },    { "BA", "بوسنی" },         { "BE", "بلژیک" },        { "BG", "بلغارستان" },
            { "BH", "بحرین" },         { "BR", "برزیل" },        { "BY", "بلاروس" },        { "CA", "کانادا" },       { "CH", "سوئیس" },
            { "CL", "شیلی" },          { "CN", "چین" },          { "CO", "کلمبیا" },        { "CY", "قبرس" },         { "CZ", "چک" },
            { "DE", "آلمان" },         { "DK", "دانمارک" },      { "EE", "استونی" },        { "EG", "مصر" },          { "ES", "اسپانیا" },
            { "FI", "فنلاند" },        { "FR", "فرانسه" },       { "GB", "انگلیس" },        { "GE", "گرجستان" },      { "GR", "یونان" },
            { "HK", "هنگ‌کنگ" },       { "HR", "کرواسی" },       { "HU", "مجارستان" },      { "ID", "اندونزی" },      { "IE", "ایرلند" },
            { "IL", "اسرائیل" },       { "IN", "هند" },          { "IQ", "عراق" },          { "IR", "ایران" },        { "IS", "ایسلند" },
            { "IT", "ایتالیا" },       { "JP", "ژاپن" },         { "KR", "کره‌ی جنوبی" },   { "KW", "کویت" },         { "KZ", "قزاقستان" },
            { "LT", "لیتوانی" },       { "LU", "لوکزامبورگ" },   { "LV", "لتونی" },         { "MD", "مولداوی" },      { "MX", "مکزیک" },
            { "MY", "مالزی" },         { "NL", "هلند" },         { "NO", "نروژ" },          { "NZ", "نیوزیلند" },     { "OM", "عمان" },
            { "PH", "فیلیپین" },       { "PK", "پاکستان" },      { "PL", "لهستان" },        { "PT", "پرتغال" },       { "QA", "قطر" },
            { "RO", "رومانی" },        { "RS", "صربستان" },      { "RU", "روسیه" },         { "SA", "عربستان" },      { "SE", "سوئد" },
            { "SG", "سنگاپور" },       { "SI", "اسلوونی" },      { "SK", "اسلواکی" },       { "TH", "تایلند" },       { "TR", "ترکیه" },
            { "TW", "تایوان" },        { "UA", "اوکراین" },      { "US", "آمریکا" },        { "UZ", "ازبکستان" },     { "VN", "ویتنام" },
            { "ZA", "آفریقای جنوبی" }
        };
        return names;
    }

    QString countryName(const QString &code)
    {
        if (QGuiApplication::layoutDirection() == Qt::RightToLeft && persianCountryNames().contains(code)) {
            return persianCountryNames().value(code);
        }
        const QLocale::Territory territory = QLocale::codeToTerritory(code);
        return territory == QLocale::AnyTerritory ? QString() : QLocale::territoryToString(territory);
    }
}

LocationUiController::LocationUiController(PanelSubscriptionController *panelSubscriptionController, ServersController *serversController,
                                           QObject *parent)
    : QObject(parent), m_panelSubscriptionController(panelSubscriptionController), m_serversController(serversController)
{
    connect(m_panelSubscriptionController, &PanelSubscriptionController::savedAccountsChanged, this, &LocationUiController::load);
    connect(m_panelSubscriptionController, &PanelSubscriptionController::refreshFinished, this, &LocationUiController::refresh);
}

bool LocationUiController::isAvailable() const
{
    return !m_state.value(QStringLiteral("locked")).toBool() && !m_state.value(QStringLiteral("choices")).toArray().isEmpty();
}

QString LocationUiController::currentId() const
{
    return m_state.value(QStringLiteral("currentId")).toString();
}

QVariantList LocationUiController::locations() const
{
    QVariantList list;
    for (const QJsonValue &value : m_state.value(QStringLiteral("choices")).toArray()) {
        const QJsonObject choice = value.toObject();
        list.append(describe(choice.value(QStringLiteral("id")).toString(), choice.value(QStringLiteral("name")).toString(),
                             choice.value(QStringLiteral("locationCode")).toString()));
    }
    return list;
}

QVariantMap LocationUiController::current() const
{
    const QString effectiveId = m_state.value(QStringLiteral("effectiveId")).toString();
    for (const QVariant &location : locations()) {
        if (location.toMap().value(QStringLiteral("id")).toString() == effectiveId) {
            return location.toMap();
        }
    }
    return describe(effectiveId, m_state.value(QStringLiteral("effectiveName")).toString(), QString());
}

QVariantMap LocationUiController::describe(const QString &id, const QString &name, const QString &locationCode) const
{
    const QString code = locationCode.isEmpty() ? flagEmoji::countryCode(name) : locationCode.toUpper();
    const QString country = countryName(code);
    const QString remark = flagEmoji::withoutFlags(name);
    const QString englishCountry = QLocale::territoryToString(QLocale::codeToTerritory(code));
    const bool onlyCountry = !country.isEmpty()
            && (remark.isEmpty() || remark == country || remark.compare(englishCountry, Qt::CaseInsensitive) == 0
                || remark.compare(englishCountry + QStringLiteral(" pool"), Qt::CaseInsensitive) == 0);
    const int ping = m_pings.value(id, 0);
    return { { QStringLiteral("id"), id },
             { QStringLiteral("title"), onlyCountry ? country : remark },
             { QStringLiteral("note"), onlyCountry ? QString() : country },
             { QStringLiteral("code"), code.toLower() },
             { QStringLiteral("ping"), qMax(0, ping) },
             { QStringLiteral("reachable"), ping != unreachablePing } };
}

void LocationUiController::load()
{
    const PanelServerRef server = m_panelSubscriptionController->serverRef(m_serversController->getDefaultServerId());
    if (server.apiUrl == m_server.apiUrl && server.nodeId == m_server.nodeId) {
        return;
    }
    m_server = server;
    m_pings.clear();
    setPending(false);
    applyState(m_panelSubscriptionController->savedLocationState(server));
    refresh();
}

void LocationUiController::refresh()
{
    if (m_server.apiUrl.isEmpty()) {
        return;
    }
    const PanelServerRef server = m_server;
    const QUrl url(server.apiUrl + QStringLiteral("/outbound?serverId=") + server.nodeId);
    m_panelSubscriptionController->requestJson("GET", url, {}, [this, server](int status, const QJsonObject &response) {
        if (status != 200 || server.nodeId != m_server.nodeId || server.apiUrl != m_server.apiUrl || m_pending) {
            return;
        }
        const QJsonObject state = response.value(QStringLiteral("data")).toObject();
        applyState(state);
        m_panelSubscriptionController->saveLocationState(server, state);
        if (isAvailable()) {
            refreshPings();
        }
    });
}

void LocationUiController::refreshPings()
{
    const PanelServerRef server = m_server;
    const QUrl url(server.apiUrl + QStringLiteral("/ping?serverId=") + server.nodeId);
    m_panelSubscriptionController->requestJson("GET", url, {}, [this, server](int status, const QJsonObject &response) {
        if (status != 200 || server.nodeId != m_server.nodeId || server.apiUrl != m_server.apiUrl) {
            return;
        }
        m_pings.clear();
        for (const QJsonValue &value : response.value(QStringLiteral("data")).toObject().value(QStringLiteral("outbounds")).toArray()) {
            const QJsonObject ping = value.toObject();
            m_pings.insert(ping.value(QStringLiteral("id")).toString(),
                           ping.value(QStringLiteral("ok")).toBool() ? ping.value(QStringLiteral("latencyMs")).toInt() : unreachablePing);
        }
        emit locationsChanged();
    });
}

void LocationUiController::select(const QString &locationId)
{
    if (m_pending || locationId == currentId()) {
        return;
    }
    setPending(true, locationId);

    const PanelServerRef server = m_server;
    const QJsonObject body { { QStringLiteral("id"), locationId }, { QStringLiteral("serverId"), server.nodeId } };
    m_panelSubscriptionController->requestJson("PUT", QUrl(server.apiUrl + QStringLiteral("/outbound")), body,
                                               [this, server](int status, const QJsonObject &response) {
        if (server.nodeId != m_server.nodeId || server.apiUrl != m_server.apiUrl) {
            return;
        }
        setPending(false);
        if (status != 200) {
            emit errorOccurred(status == 0 ? tr("Could not reach the panel. Check your internet connection.")
                                           : tr("This country can't be selected right now."));
            return;
        }
        const QJsonObject state = response.value(QStringLiteral("data")).toObject();
        applyState(state);
        m_panelSubscriptionController->saveLocationState(server, state);
        emit selected();
    });
}

void LocationUiController::applyState(const QJsonObject &state)
{
    m_state = state;
    emit locationsChanged();
}

void LocationUiController::setPending(bool pending, const QString &locationId)
{
    m_pending = pending;
    m_pendingId = locationId;
    emit pendingChanged();
}
