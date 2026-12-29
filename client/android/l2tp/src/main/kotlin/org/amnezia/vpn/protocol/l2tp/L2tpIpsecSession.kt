package org.amnezia.vpn.protocol.l2tp

import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetAddress
import java.net.SocketException
import java.net.SocketTimeoutException

class L2tpLinkInfo(val address: InetAddress, val dnsServers: List<InetAddress>)

class L2tpIpsecSession(
    private val server: InetAddress,
    user: String,
    password: String,
    private val psk: String,
    private val socket: DatagramSocket,
    private val localAddress: InetAddress,
    private val log: (String) -> Unit
) {
    @Volatile
    var rxBytes = 0L
        private set

    @Volatile
    var txBytes = 0L
        private set

    @Volatile
    private var closed = false
    private lateinit var ike: IkeSession
    private lateinit var esp: Esp
    private val link = L2tpLink(::sendL2tp, user, password, log)
    private val buffer = ByteArray(65535)
    private var lastReceive = 0L
    private var lastKeepalive = 0L
    private var deliver: (ByteArray, Int, Int) -> Unit = { _, _, _ -> }

    init {
        link.ppp.onIp = { data, offset, length ->
            rxBytes += length
            deliver(data, offset, length)
        }
    }

    fun connect(timeoutMs: Long = 30000): L2tpLinkInfo {
        ike = IkeSession(socket, server, psk.toByteArray(Charsets.UTF_8), localAddress, log)
        esp = Esp(ike.establish())
        log("IPsec is up")
        link.start()
        val deadline = System.currentTimeMillis() + timeoutMs
        lastReceive = System.currentTimeMillis()
        while (!link.ppp.up) {
            if (closed) throw L2tpException("Connection cancelled")
            if (System.currentTimeMillis() > deadline) throw L2tpException("L2TP did not come up")
            pump()
        }
        return L2tpLinkInfo(link.ppp.localAddress, link.ppp.dnsServers)
    }

    fun run(deliver: (ByteArray, Int, Int) -> Unit) {
        this.deliver = deliver
        while (!closed) pump()
    }

    fun send(packet: ByteArray, offset: Int, length: Int) {
        if (closed) return
        txBytes += length
        link.sendIp(packet, offset, length)
    }

    fun close() {
        if (closed) return
        closed = true
        runCatching {
            link.ppp.terminate()
            link.stop()
            ike.delete()
        }
        socket.close()
    }

    private fun sendL2tp(head: ByteArray, body: ByteArray, offset: Int, length: Int) {
        val packet = esp.seal(head, body, offset, length)
        socket.send(DatagramPacket(packet, packet.size, server, NAT_T_PORT))
    }

    private fun pump() {
        socket.soTimeout = 500
        val packet = DatagramPacket(buffer, buffer.size)
        try {
            socket.receive(packet)
            handle(packet)
        } catch (e: SocketTimeoutException) {
        } catch (e: SocketException) {
            if (closed) return
            throw e
        }
        tick()
    }

    private fun handle(packet: DatagramPacket) {
        if (packet.address != server || packet.port != NAT_T_PORT) return
        val length = packet.length
        lastReceive = System.currentTimeMillis()
        if (length < 4) return
        if (buffer.u32(0) == 0) {
            val message = buffer.copyOfRange(4, length)
            if (ike.isOwnMessage(message) && ike.handleInformational(message)) {
                throw L2tpException("The L2TP server closed the connection")
            }
            return
        }
        val end = esp.open(buffer, length)
        if (end >= 0) link.receive(buffer, esp.payloadOffset, end)
    }

    private fun tick() {
        val now = System.currentTimeMillis()
        link.tick(now)
        if (now - lastKeepalive > 20000) {
            lastKeepalive = now
            socket.send(DatagramPacket(byteArrayOf(0xff.toByte()), 1, server, NAT_T_PORT))
        }
        if (now - lastReceive > 75000) throw L2tpException("The L2TP server stopped answering")
    }
}
