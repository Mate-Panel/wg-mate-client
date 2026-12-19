#include "openVpnConfigurator.h"

#include <QCoreApplication>
#include <QRegularExpression>

#include "core/utils/constants/protocolConstants.h"
#include "core/utils/routeModes.h"

using namespace amnezia;

namespace
{
    QString withoutUnsafeDirectives(const QString &config)
    {
        static const QStringList unsafeDirectives {
            "script-security", "up", "down", "route-up", "route-pre-down", "ipchange", "tls-verify", "auth-user-pass-verify",
            "client-connect", "client-disconnect", "client-crresponse", "learn-address", "dns-updown", "plugin", "pkcs11-providers",
            "providers", "engine", "iproute", "win-sys", "config", "cd", "chroot", "tmp-dir", "log", "log-append", "status",
            "writepid", "replay-persist", "tls-export-cert", "daemon"
        };
        static const QRegularExpression separators("\\s+");
        static const QRegularExpression quoting("[\"'\\\\]");

        QStringList lines;
        for (const QString &line : config.split('\n')) {
            QStringList words = QString(line).remove(quoting).split(separators, Qt::SkipEmptyParts);
            if (words.size() > 2 && words.at(0) == "setenv" && words.at(1) == "opt") {
                words.remove(0, 2);
            }
            QString directive = words.value(0);
            if (directive.startsWith("--")) {
                directive.remove(0, 2);
            }
            if (!unsafeDirectives.contains(directive) && !directive.startsWith("management")) {
                lines.append(line);
            }
        }
        return lines.join('\n');
    }
}

OpenVpnConfigurator::OpenVpnConfigurator(QObject *parent) : ConfiguratorBase(parent)
{
}

ProtocolConfig OpenVpnConfigurator::processConfigWithLocalSettings(const ConnectionSettings &settings,
                                                                   ProtocolConfig protocolConfig)
{
    applyDnsToNativeConfig(settings.dns, protocolConfig);

    QString config = withoutUnsafeDirectives(protocolConfig.nativeConfig());

    if (settings.dns.isCustom) {
        static const QRegularExpression dnsOptions("(^|\\n)\\s*dhcp-option\\s+DNS[^\\n]*");
        config.remove(dnsOptions);
        config.append("\ndhcp-option DNS " + settings.dns.primaryDns);
        if (settings.dns.secondaryDns != settings.dns.primaryDns) {
            config.append("\ndhcp-option DNS " + settings.dns.secondaryDns);
        }
        config.append("\npull-filter ignore \"dhcp-option DNS\"\n");
    }

    QRegularExpression regex("redirect-gateway.*");
    config.replace(regex, "");

    if (settings.dns.primaryDns.contains(protocols::dns::amneziaDnsIp)) {
        QRegularExpression dnsRegex("dhcp-option DNS " + settings.dns.secondaryDns);
        config.replace(dnsRegex, "");
    }

    if (!settings.splitTunneling.isSitesSplitTunnelingEnabled) {
        config.append("\nredirect-gateway def1 ipv6 bypass-dhcp\n");
        config.append("block-ipv6\n");
    } else if (settings.splitTunneling.routeMode == RouteMode::VpnOnlyForwardSites) {
        // no redirect-gateway
#ifdef AMNEZIA_DESKTOP
        config.append("\npull-filter ignore \"redirect-gateway\"\n");
#endif
    } else if (settings.splitTunneling.routeMode == RouteMode::VpnAllExceptSites) {
#if !defined(Q_OS_ANDROID) && !defined(Q_OS_IOS) && !defined(MACOS_NE)
        config.append("\nredirect-gateway ipv6 !ipv4 bypass-dhcp\n");
#endif
        config.append("block-ipv6\n");
    }

#ifndef MZ_WINDOWS
    config.replace("block-outside-dns", "");
#endif

#if (defined(MZ_MACOS) || defined(MZ_LINUX))
    config.append(QString("\nscript-security 2\n"
                         "up %1/update-resolv-conf.sh\n"
                         "down %1/update-resolv-conf.sh\n")
                  .arg(qApp->applicationDirPath()));
#endif

    protocolConfig.setNativeConfig(config);
    return protocolConfig;
}
