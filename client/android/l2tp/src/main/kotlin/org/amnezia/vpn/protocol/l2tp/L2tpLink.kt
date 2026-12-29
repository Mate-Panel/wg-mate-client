package org.amnezia.vpn.protocol.l2tp

import java.net.Inet4Address
import java.net.InetAddress

private const val FLAG_TYPE = 0x8000
private const val FLAG_LENGTH = 0x4000
private const val FLAG_SEQUENCE = 0x0800
private const val FLAG_OFFSET = 0x0200

private const val SCCRQ = 1
private const val SCCRP = 2
private const val SCCCN = 3
private const val STOPCCN = 4
private const val ICRQ = 10
private const val ICRP = 11
private const val ICCN = 12
private const val CDN = 14

private const val PROTOCOL_IP = 0x0021
private const val PROTOCOL_LCP = 0xc021
private const val PROTOCOL_CHAP = 0xc223
private const val PROTOCOL_IPCP = 0x8021

private val NONE = ByteArray(0)

internal class L2tpLink(private val transport: (ByteArray, ByteArray, Int, Int) -> Unit, user: String, password: String, private val log: (String) -> Unit) {
    private val myTunnel = secureRandom.nextInt(65534) + 1
    private val mySession = secureRandom.nextInt(65534) + 1
    private var peerTunnel = 0
    private var peerSession = 0
    private var ns = 0
    private var nr = 0
    private val unacked = ArrayDeque<Pair<Int, ByteArray>>()
    private var lastSent = 0L
    private var retries = 0
    val ppp = Ppp(::sendData, user, password, log)

    fun start() {
        sendControl(
            0,
            avp(0, Bytes().u16(SCCRQ).build()),
            avp(2, Bytes().u16(0x0100).build()),
            avp(7, "matelink".toByteArray()),
            avp(3, Bytes().u32(3).build()),
            avp(9, Bytes().u16(myTunnel).build()),
            avp(10, Bytes().u16(4).build())
        )
    }

    fun stop() {
        if (peerTunnel == 0) return
        sendControl(
            0,
            avp(0, Bytes().u16(STOPCCN).build()),
            avp(9, Bytes().u16(myTunnel).build()),
            avp(1, Bytes().u16(1).build())
        )
    }

    fun tick(now: Long) {
        ppp.tick(now)
        if (unacked.isEmpty() || now - lastSent < 1000) return
        if (++retries > 10) throw L2tpException("The L2TP server stopped answering")
        lastSent = now
        unacked.forEach { (_, message) -> transport(message.copyOf().also(::stampNr), NONE, 0, 0) }
    }

    fun receive(data: ByteArray, start: Int, end: Int) {
        if (end - start < 6) return
        val flags = data.u16(start)
        if (flags and 0x000f != 2) return
        var offset = start + 2
        if (flags and FLAG_LENGTH != 0) offset += 2
        offset += 4
        if (flags and FLAG_TYPE == 0) {
            if (flags and FLAG_SEQUENCE != 0) offset += 4
            if (flags and FLAG_OFFSET != 0) offset += 2 + data.u16(offset)
            if (offset < end) ppp.receive(data, offset, end)
            return
        }
        val messageNs = data.u16(offset)
        val messageNr = data.u16(offset + 2)
        offset += 4
        while (unacked.isNotEmpty() && before(unacked.first().first, messageNr)) {
            unacked.removeFirst()
            retries = 0
        }
        if (offset >= end) return
        if (messageNs != nr) {
            sendZlb()
            return
        }
        nr = (nr + 1) and 0xffff
        val avps = parseAvps(data, offset, end)
        val type = avps[0]?.u16(0)
        when (type) {
            SCCRP -> {
                peerTunnel = avps[9]?.u16(0) ?: throw L2tpException("Bad L2TP reply")
                sendControl(0, avp(0, Bytes().u16(SCCCN).build()))
                sendControl(
                    0,
                    avp(0, Bytes().u16(ICRQ).build()),
                    avp(14, Bytes().u16(mySession).build()),
                    avp(15, Bytes().u32(1).build())
                )
            }
            ICRP -> {
                peerSession = avps[14]?.u16(0) ?: throw L2tpException("Bad L2TP reply")
                sendControl(
                    peerSession,
                    avp(0, Bytes().u16(ICCN).build()),
                    avp(24, Bytes().u32(100000000).build()),
                    avp(19, Bytes().u32(1).build())
                )
                log("L2TP session is up")
                ppp.start()
            }
            STOPCCN, CDN -> throw L2tpException("The L2TP server closed the connection")
            else -> sendZlb()
        }
    }

    fun sendIp(packet: ByteArray, offset: Int, length: Int) {
        if (peerSession == 0) return
        val head = Bytes().u16(FLAG_LENGTH or 2).u16(length + 12).u16(peerTunnel).u16(peerSession).u8(0xff).u8(0x03).u16(PROTOCOL_IP).build()
        transport(head, packet, offset, length)
    }

    private fun sendData(frame: ByteArray) {
        if (peerSession == 0) return
        val message = Bytes().u16(FLAG_LENGTH or 2).u16(frame.size + 8).u16(peerTunnel).u16(peerSession).bytes(frame).build()
        transport(message, NONE, 0, 0)
    }

    private fun sendControl(session: Int, vararg avps: ByteArray) {
        val body = avps.fold(ByteArray(0)) { all, item -> all + item }
        val message = Bytes().u16(FLAG_TYPE or FLAG_LENGTH or FLAG_SEQUENCE or 2).u16(body.size + 12)
            .u16(peerTunnel).u16(session).u16(ns).u16(nr).bytes(body).build()
        unacked.addLast(ns to message)
        ns = (ns + 1) and 0xffff
        lastSent = System.currentTimeMillis()
        transport(message, NONE, 0, 0)
    }

    private fun sendZlb() {
        transport(Bytes().u16(FLAG_TYPE or FLAG_LENGTH or FLAG_SEQUENCE or 2).u16(12).u16(peerTunnel).u16(0).u16(ns).u16(nr).build(), NONE, 0, 0)
    }

    private fun stampNr(message: ByteArray) {
        message[10] = (nr ushr 8).toByte()
        message[11] = nr.toByte()
    }

    private fun before(sequence: Int, acknowledged: Int) = ((acknowledged - sequence) and 0xffff) in 1..0x7fff

    private fun avp(type: Int, value: ByteArray) = Bytes().u16(0x8000 or (value.size + 6)).u16(0).u16(type).bytes(value).build()

    private fun parseAvps(data: ByteArray, start: Int, end: Int): Map<Int, ByteArray> {
        val avps = mutableMapOf<Int, ByteArray>()
        var offset = start
        while (offset + 6 <= end) {
            val length = data.u16(offset) and 0x03ff
            if (length < 6 || offset + length > end) break
            if (data.u16(offset + 2) == 0) avps[data.u16(offset + 4)] = data.copyOfRange(offset + 6, offset + length)
            offset += length
        }
        return avps
    }
}

internal class Ppp(private val sendFrame: (ByteArray) -> Unit, private val user: String, private val password: String, private val log: (String) -> Unit) {
    private val magic = secureRandom.nextInt()
    private var identifier = 0
    private var started = false
    private var lcpLocal = false
    private var lcpPeer = false
    private var authenticated = false
    private var ipcpLocal = false
    private var ipcpPeer = false
    private var lcpOptions = mutableListOf(5 to u32Bytes(magic))
    private val ipcpOptions = linkedMapOf(3 to ByteArray(4), 129 to ByteArray(4), 131 to ByteArray(4))
    private var lastLcpRequest = 0L
    private var lastIpcpRequest = 0L
    private var lastEcho = 0L
    private var expectedAuthenticator: String? = null
    var onIp: (ByteArray, Int, Int) -> Unit = { _, _, _ -> }

    val up get() = lcpLocal && lcpPeer && authenticated && ipcpLocal && ipcpPeer

    val localAddress: InetAddress get() = Inet4Address.getByAddress(ipcpOptions[3])

    val dnsServers: List<InetAddress>
        get() = listOf(129, 131).mapNotNull { ipcpOptions[it] }.filter { it.any { byte -> byte != 0.toByte() } }
            .map { Inet4Address.getByAddress(it) }

    fun start() {
        started = true
        sendLcpRequest()
    }

    fun terminate() {
        if (started) send(PROTOCOL_LCP, 5, ++identifier, ByteArray(0))
    }

    fun tick(now: Long) {
        if (!started) return
        if (!lcpLocal && now - lastLcpRequest > 2000) sendLcpRequest()
        if (authenticated && !ipcpLocal && now - lastIpcpRequest > 2000) sendIpcpRequest()
        if (up && now - lastEcho > 20000) {
            lastEcho = now
            send(PROTOCOL_LCP, 9, ++identifier, u32Bytes(magic))
        }
    }

    fun receive(data: ByteArray, start: Int, end: Int) {
        var offset = start
        if (end - offset >= 2 && data.u8(offset) == 0xff && data.u8(offset + 1) == 0x03) offset += 2
        if (offset >= end) return
        val protocol: Int
        if (data.u8(offset) and 1 == 1) {
            protocol = data.u8(offset)
            offset += 1
        } else {
            if (offset + 2 > end) return
            protocol = data.u16(offset)
            offset += 2
        }
        if (protocol == PROTOCOL_IP) {
            onIp(data, offset, end - offset)
            return
        }
        if (offset + 4 > end) return
        val code = data.u8(offset)
        val id = data.u8(offset + 1)
        val length = minOf(data.u16(offset + 2), end - offset)
        val body = data.copyOfRange(offset + 4, offset + length)
        when (protocol) {
            PROTOCOL_LCP -> lcp(code, id, body, data.copyOfRange(offset, offset + length))
            PROTOCOL_CHAP -> chap(code, id, body)
            PROTOCOL_IPCP -> ipcp(code, id, body)
            else -> send(PROTOCOL_LCP, 8, ++identifier, Bytes().u16(protocol).bytes(data.copyOfRange(offset, offset + length)).build())
        }
    }

    private fun lcp(code: Int, id: Int, body: ByteArray, packet: ByteArray) {
        when (code) {
            1 -> answerRequest(PROTOCOL_LCP, id, body) { type, value ->
                when (type) {
                    1, 2, 5 -> Answer.ACK
                    3 -> if (value.size == 3 && value.u16(0) == PROTOCOL_CHAP && value.u8(2) == 0x81) Answer.ACK else Answer.NAK
                    else -> Answer.REJECT
                }
            }.also { if (it) lcpPeer = true }
            2 -> if (id == identifier) lcpLocal = true
            3, 4 -> {
                val types = parseOptions(body).map { it.first }.toSet()
                lcpOptions = lcpOptions.filterNot { it.first in types }.toMutableList()
                sendLcpRequest()
            }
            5 -> {
                send(PROTOCOL_LCP, 6, id, ByteArray(0))
                throw L2tpException("The L2TP server closed the connection")
            }
            9 -> send(PROTOCOL_LCP, 10, id, u32Bytes(magic) + body.copyOfRange(minOf(4, body.size), body.size))
            else -> if (code !in 6..12) log("Ignored LCP code $code of ${packet.size} bytes")
        }
    }

    private fun chap(code: Int, id: Int, body: ByteArray) {
        when (code) {
            1 -> {
                val size = body.u8(0)
                val challenge = body.copyOfRange(1, 1 + size)
                val peerChallenge = randomBytes(16)
                val userBytes = user.toByteArray(Charsets.UTF_8)
                val challengeHash = digest("SHA-1", peerChallenge, challenge, userBytes).copyOf(8)
                val passwordHash = md4(password.toByteArray(Charsets.UTF_16LE))
                val zeroPadded = passwordHash.copyOf(21)
                val ntResponse = desEncrypt(zeroPadded, 0, challengeHash) + desEncrypt(zeroPadded, 7, challengeHash) +
                    desEncrypt(zeroPadded, 14, challengeHash)
                val value = peerChallenge + ByteArray(8) + ntResponse + byteArrayOf(0)
                val first = digest("SHA-1", md4(passwordHash), ntResponse, "Magic server to client signing constant".toByteArray())
                val second = digest("SHA-1", first, challengeHash, "Pad to make it do more than one iteration".toByteArray())
                expectedAuthenticator = "S=" + second.joinToString("") { "%02X".format(it) }
                send(PROTOCOL_CHAP, 2, id, Bytes().u8(value.size).bytes(value).bytes(userBytes).build())
            }
            3 -> {
                val message = String(body, Charsets.ISO_8859_1)
                val expected = expectedAuthenticator
                if (expected == null || !message.uppercase().contains(expected)) {
                    throw L2tpException("The L2TP server could not be verified")
                }
                authenticated = true
                log("L2TP login accepted")
                sendIpcpRequest()
            }
            4 -> throw L2tpException("The L2TP username or password is wrong")
        }
    }

    private fun ipcp(code: Int, id: Int, body: ByteArray) {
        when (code) {
            1 -> answerRequest(PROTOCOL_IPCP, id, body) { type, _ -> if (type == 3) Answer.ACK else Answer.REJECT }
                .also { if (it) ipcpPeer = true }
            2 -> if (id == identifier) ipcpLocal = true
            3 -> {
                parseOptions(body).forEach { (type, value) -> if (ipcpOptions.containsKey(type) && value.size == 4) ipcpOptions[type] = value }
                sendIpcpRequest()
            }
            4 -> {
                parseOptions(body).forEach { (type, _) -> if (type != 3) ipcpOptions.remove(type) }
                sendIpcpRequest()
            }
        }
    }

    private enum class Answer { ACK, NAK, REJECT }

    private fun answerRequest(protocol: Int, id: Int, body: ByteArray, decide: (Int, ByteArray) -> Answer): Boolean {
        val options = parseOptions(body)
        val decisions = options.map { (type, value) -> Triple(type, value, decide(type, value)) }
        val rejected = decisions.filter { it.third == Answer.REJECT }
        val naked = decisions.filter { it.third == Answer.NAK }
        return when {
            rejected.isNotEmpty() -> false.also { send(protocol, 4, id, encodeOptions(rejected.map { it.first to it.second })) }
            naked.isNotEmpty() -> false.also {
                send(protocol, 3, id, encodeOptions(naked.map { it.first to Bytes().u16(PROTOCOL_CHAP).u8(0x81).build() }))
            }
            else -> true.also { send(protocol, 2, id, body) }
        }
    }

    private fun sendLcpRequest() {
        lastLcpRequest = System.currentTimeMillis()
        send(PROTOCOL_LCP, 1, ++identifier, encodeOptions(lcpOptions))
    }

    private fun sendIpcpRequest() {
        lastIpcpRequest = System.currentTimeMillis()
        send(PROTOCOL_IPCP, 1, ++identifier, encodeOptions(ipcpOptions.map { it.key to it.value }))
    }

    private fun send(protocol: Int, code: Int, id: Int, body: ByteArray) {
        sendFrame(Bytes().u8(0xff).u8(0x03).u16(protocol).u8(code).u8(id).u16(body.size + 4).bytes(body).build())
    }

    private fun parseOptions(body: ByteArray): List<Pair<Int, ByteArray>> {
        val options = mutableListOf<Pair<Int, ByteArray>>()
        var offset = 0
        while (offset + 2 <= body.size) {
            val length = body.u8(offset + 1)
            if (length < 2 || offset + length > body.size) break
            options += body.u8(offset) to body.copyOfRange(offset + 2, offset + length)
            offset += length
        }
        return options
    }

    private fun encodeOptions(options: List<Pair<Int, ByteArray>>): ByteArray {
        val out = Bytes()
        options.forEach { (type, value) -> out.u8(type).u8(value.size + 2).bytes(value) }
        return out.build()
    }
}
