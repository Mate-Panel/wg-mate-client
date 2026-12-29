package org.amnezia.vpn.protocol.l2tp

import android.net.VpnService.Builder
import android.os.ParcelFileDescriptor
import java.io.FileInputStream
import java.io.FileOutputStream
import java.net.DatagramSocket
import java.net.Inet4Address
import java.net.InetAddress
import kotlin.concurrent.thread
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.amnezia.vpn.protocol.Protocol
import org.amnezia.vpn.protocol.ProtocolConfig
import org.amnezia.vpn.protocol.ProtocolState.CONNECTED
import org.amnezia.vpn.protocol.ProtocolState.DISCONNECTED
import org.amnezia.vpn.protocol.ProtocolState.RECONNECTING
import org.amnezia.vpn.protocol.Statistics
import org.amnezia.vpn.protocol.VpnException
import org.amnezia.vpn.protocol.VpnStartException
import org.amnezia.vpn.util.Log
import org.amnezia.vpn.util.net.InetNetwork
import org.json.JSONObject

private const val TAG = "L2tp"

class L2tp : Protocol() {

    private var config: JSONObject? = null

    @Volatile
    private var session: L2tpIpsecSession? = null
    private var tunnel: ParcelFileDescriptor? = null

    @Volatile
    private var stopping = false

    override val detectsDeadPeer: Boolean = false

    override val statistics: Statistics
        get() {
            val current = session ?: return Statistics.EMPTY_STATISTICS
            return Statistics.build {
                setRxBytes(current.rxBytes)
                setTxBytes(current.txBytes)
            }
        }

    override fun internalInit() {}

    override suspend fun startVpn(config: JSONObject, vpnBuilder: Builder, protect: (Int) -> Boolean) {
        this.config = config
        withContext(Dispatchers.IO) { start(config, vpnBuilder, protect) }
    }

    override fun stopVpn() {
        stopTunnel()
        state.value = DISCONNECTED
    }

    override fun reconnectVpn(vpnBuilder: Builder, protect: (Int) -> Boolean) {
        start(config ?: throw VpnException("Reconnect config is empty"), vpnBuilder, protect)
    }

    private fun start(config: JSONObject, vpnBuilder: Builder, protect: (Int) -> Boolean) {
        session?.close()
        session = null
        stopping = false
        val data = config.getJSONObject("ikev2_config_data")
        val server = InetAddress.getAllByName(data.getString("hostName")).firstOrNull { it is Inet4Address }
            ?: throw VpnStartException("The L2TP server has no IPv4 address")
        val socket = DatagramSocket()
        protectSocket(socket, protect)
        val localAddress = DatagramSocket().use { probe ->
            protectSocket(probe, protect)
            probe.connect(server, NAT_T_PORT)
            probe.localAddress
        }
        val newSession = L2tpIpsecSession(
            server,
            data.getString("userName"),
            data.getString("password"),
            data.getString("psk_key"),
            socket,
            localAddress
        ) { Log.i(TAG, it) }
        session = newSession
        val link = try {
            newSession.connect(20000)
        } catch (e: Exception) {
            newSession.close()
            session = null
            throw VpnStartException(e.message ?: "L2TP connection failed")
        }

        val protocolConfig = ProtocolConfig.build(true) {
            addAddress(InetNetwork(link.address, 32))
            val dns = listOfNotNull(config.optString("dns1"), config.optString("dns2")).filter { it.isNotBlank() }
            if (dns.isEmpty()) link.dnsServers.forEach(::addDnsServer) else dns.forEach { addDnsServer(InetAddress.getByName(it)) }
            addRoute(InetNetwork(InetAddress.getByName("0.0.0.0"), 0))
            addRoute(InetNetwork(InetAddress.getByName("::"), 0))
            setMtu(1280)
            configSplitTunneling(config)
            configAppSplitTunneling(config)
        }
        buildVpnInterface(protocolConfig, vpnBuilder)
        val tun = vpnBuilder.establish()
        if (tun == null) {
            newSession.close()
            session = null
            throw VpnStartException("Create VPN interface: permission not granted or revoked")
        }
        runCatching { tunnel?.close() }
        tunnel = tun

        val output = FileOutputStream(tun.fileDescriptor)
        thread(name = "l2tp-receive") {
            try {
                newSession.run { packet, offset, length -> output.write(packet, offset, length) }
            } catch (e: Exception) {
                if (!stopping && session === newSession) {
                    Log.e(TAG, "L2TP stopped: ${e.message}")
                    newSession.close()
                    state.value = RECONNECTING
                }
            }
        }
        thread(name = "l2tp-send") {
            val input = FileInputStream(tun.fileDescriptor)
            val buffer = ByteArray(65535)
            try {
                while (!stopping) {
                    val length = input.read(buffer)
                    if (length <= 0) break
                    if (buffer[0].toInt() ushr 4 == 4) newSession.send(buffer, 0, length)
                }
            } catch (_: Exception) {
            }
        }
        state.value = CONNECTED
    }

    private fun stopTunnel() {
        stopping = true
        session?.close()
        session = null
        runCatching { tunnel?.close() }
        tunnel = null
    }

    private fun protectSocket(socket: DatagramSocket, protect: (Int) -> Boolean) {
        val protected = ParcelFileDescriptor.fromDatagramSocket(socket).use { protect(it.fd) }
        if (!protected) {
            socket.close()
            throw VpnStartException("Protect VPN interface: permission not granted or revoked")
        }
    }
}
