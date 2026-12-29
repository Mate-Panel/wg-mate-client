package org.amnezia.vpn.protocol.l2tp

import java.io.ByteArrayOutputStream
import java.math.BigInteger
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetAddress
import java.net.SocketTimeoutException

class L2tpException(message: String) : Exception(message)

internal class Bytes {
    private val out = ByteArrayOutputStream()
    fun u8(value: Int) = apply { out.write(value) }
    fun u16(value: Int) = apply { out.write(value ushr 8); out.write(value) }
    fun u32(value: Int) = apply { u16(value ushr 16); u16(value and 0xffff) }
    fun bytes(value: ByteArray) = apply { out.write(value) }
    fun attr(type: Int, value: Int) = apply { u16(0x8000 or type); u16(value) }
    fun longAttr(type: Int, value: Int) = apply { u16(type); u16(4); u32(value) }
    fun build(): ByteArray = out.toByteArray()
}

internal fun ByteArray.u8(offset: Int) = this[offset].toInt() and 0xff
internal fun ByteArray.u16(offset: Int) = (u8(offset) shl 8) or u8(offset + 1)
internal fun ByteArray.u32(offset: Int) = (u16(offset) shl 16) or u16(offset + 2)
internal fun u32Bytes(value: Int) = Bytes().u32(value).build()
internal fun ByteArray.putU32(offset: Int, value: Int) {
    for (i in 0..3) this[offset + i] = (value ushr (24 - 8 * i)).toByte()
}

private const val PAYLOAD_SA = 1
private const val PAYLOAD_KE = 4
private const val PAYLOAD_ID = 5
private const val PAYLOAD_HASH = 8
private const val PAYLOAD_NONCE = 10
private const val PAYLOAD_NOTIFY = 11
private const val PAYLOAD_DELETE = 12
private const val PAYLOAD_VID = 13
private const val PAYLOAD_NATD = 20
private const val PAYLOAD_NATOA = 21
private const val EXCHANGE_MAIN = 2
private const val EXCHANGE_INFO = 5
private const val EXCHANGE_QUICK = 32
private const val IKE_PORT = 500
const val NAT_T_PORT = 4500
private val NAT_T_VID = byteArrayOf(
    0x4a, 0x13, 0x1c, 0x81.toByte(), 0x07, 0x03, 0x58, 0x45, 0x5c, 0x57, 0x28, 0xf2.toByte(), 0x0e, 0x95.toByte(), 0x45, 0x2f
)

internal class IkeProposal(val encryption: Int, val keyBits: Int, val hash: Int, val group: DhGroup) {
    val cipher = if (encryption == 7) AES_CBC else TRIPLE_DES_CBC
    val keyBytes = if (encryption == 7) keyBits / 8 else 24
    val mac = if (hash == 4) "HmacSHA256" else "HmacSHA1"
    val digest = if (hash == 4) "SHA-256" else "SHA-1"
}

internal class EspProposal(val transform: Int, val keyBits: Int, val auth: Int) {
    val cipher = if (transform == 12) AES_CBC else TRIPLE_DES_CBC
    val encryptionKeyBytes = if (transform == 12) keyBits / 8 else 24
    val mac = if (auth == 5) "HmacSHA256" else "HmacSHA1"
    val authKeyBytes = if (auth == 5) 32 else 20
    val icvBytes = if (auth == 5) 16 else 12
}

internal class EspSa(
    val proposal: EspProposal,
    val outSpi: Int,
    val inSpi: Int,
    val outEncryptionKey: ByteArray,
    val outAuthKey: ByteArray,
    val inEncryptionKey: ByteArray,
    val inAuthKey: ByteArray
)

private class Payload(val type: Int, val body: ByteArray, val start: Int, val end: Int)

private val IKE_PROPOSALS = listOf(
    IkeProposal(7, 256, 4, MODP_2048),
    IkeProposal(7, 256, 2, MODP_2048),
    IkeProposal(7, 128, 2, MODP_2048),
    IkeProposal(5, 0, 2, MODP_2048),
    IkeProposal(7, 256, 2, MODP_1024),
    IkeProposal(7, 128, 2, MODP_1024),
    IkeProposal(5, 0, 2, MODP_1024)
)

private val ESP_PROPOSALS = listOf(
    EspProposal(12, 256, 5),
    EspProposal(12, 256, 2),
    EspProposal(12, 128, 2),
    EspProposal(3, 0, 2)
)

internal class IkeSession(
    private val socket: DatagramSocket,
    private val server: InetAddress,
    private val psk: ByteArray,
    private val localAddress: InetAddress,
    private val log: (String) -> Unit
) {
    private val initiatorCookie = randomBytes(8)
    private var responderCookie = ByteArray(8)
    private lateinit var proposal: IkeProposal
    private lateinit var skeyidD: ByteArray
    private lateinit var skeyidA: ByteArray
    private lateinit var encryptionKey: ByteArray
    private lateinit var phase1Iv: ByteArray
    private var espSa: EspSa? = null

    fun establish(): EspSa {
        mainMode()
        return quickMode().also { espSa = it }
    }

    fun isOwnMessage(data: ByteArray) = data.size >= 28 && data.copyOfRange(0, 8).contentEquals(initiatorCookie)

    fun handleInformational(message: ByteArray): Boolean {
        if (message.u8(18) != EXCHANGE_INFO || message.u8(19) and 1 == 0) return false
        val messageId = message.u32(20)
        val (plain, _) = decrypted(message, phase2Iv(messageId))
        val payloads = parse(plain, message.u8(16))
        return payloads.any { it.type == PAYLOAD_DELETE }
    }

    fun delete() {
        val sa = espSa ?: return
        val espDelete = Bytes().u32(1).u8(3).u8(4).u16(1).u32(sa.inSpi).build()
        val ikeDelete = Bytes().u32(1).u8(1).u8(16).u16(1).bytes(initiatorCookie).bytes(responderCookie).build()
        for (body in listOf(espDelete, ikeDelete)) {
            val messageId = secureRandom.nextInt() or 1
            val rest = chain(PAYLOAD_DELETE to body)
            val hash = prf(skeyidA, u32Bytes(messageId), rest)
            val plain = Bytes().u8(PAYLOAD_DELETE).u8(0).u16(hash.size + 4).bytes(hash).bytes(rest).build()
            val (message, _) = encrypted(PAYLOAD_HASH, EXCHANGE_INFO, messageId, plain, phase2Iv(messageId))
            runCatching { send(message, NAT_T_PORT) }
        }
    }

    private fun mainMode() {
        val sa = phase1Sa()
        val first = chain(PAYLOAD_SA to sa, PAYLOAD_VID to NAT_T_VID)
        val reply2 = exchange(header(PAYLOAD_SA, EXCHANGE_MAIN, 0, 0, first.size) + first, IKE_PORT) {
            it.u8(18) == EXCHANGE_MAIN && it.u8(16) == PAYLOAD_SA
        }
        responderCookie = reply2.copyOfRange(8, 16)
        val payloads2 = parse(reply2.copyOfRange(28, reply2.size), reply2.u8(16))
        proposal = selectIkeProposal(payloads2.first { it.type == PAYLOAD_SA }.body)
        if (payloads2.none { it.type == PAYLOAD_VID && it.body.contentEquals(NAT_T_VID) }) {
            throw L2tpException("The L2TP server does not support NAT traversal")
        }
        log("IKE proposal: encryption ${proposal.encryption}/${proposal.keyBits}, hash ${proposal.hash}, group ${proposal.group.id}")

        val secret = BigInteger(256, secureRandom)
        val gxi = proposal.group.publicKey(secret)
        val ni = randomBytes(32)
        val natdRemote = digest(proposal.digest, initiatorCookie, responderCookie, server.address, byteArrayOf(0x01, 0xf4.toByte()))
        val natdLocal = randomBytes(natdRemote.size)
        val third = chain(PAYLOAD_KE to gxi, PAYLOAD_NONCE to ni, PAYLOAD_NATD to natdRemote, PAYLOAD_NATD to natdLocal)
        val reply4 = exchange(header(PAYLOAD_KE, EXCHANGE_MAIN, 0, 0, third.size) + third, IKE_PORT) {
            it.u8(18) == EXCHANGE_MAIN && it.u8(16) == PAYLOAD_KE
        }
        val payloads4 = parse(reply4.copyOfRange(28, reply4.size), reply4.u8(16))
        val gxr = payloads4.first { it.type == PAYLOAD_KE }.body
        val nr = payloads4.first { it.type == PAYLOAD_NONCE }.body
        val gxy = proposal.group.sharedSecret(secret, gxr)

        val skeyid = prf(psk, ni, nr)
        skeyidD = prf(skeyid, gxy, initiatorCookie, responderCookie, byteArrayOf(0))
        skeyidA = prf(skeyid, skeyidD, gxy, initiatorCookie, responderCookie, byteArrayOf(1))
        val skeyidE = prf(skeyid, skeyidA, gxy, initiatorCookie, responderCookie, byteArrayOf(2))
        encryptionKey = expandKey(skeyidE, proposal.keyBytes)

        val idBody = Bytes().u8(1).u8(0).u16(0).bytes(localAddress.address).build()
        val hashI = prf(skeyid, gxi, gxr, initiatorCookie, responderCookie, sa, idBody)
        val iv = digest(proposal.digest, gxi, gxr).copyOf(proposal.cipher.blockSize)
        val (fifth, iv5) = encrypted(PAYLOAD_ID, EXCHANGE_MAIN, 0, chain(PAYLOAD_ID to idBody, PAYLOAD_HASH to hashI), iv)
        val reply6 = try {
            exchange(fifth, NAT_T_PORT) { it.u8(18) == EXCHANGE_MAIN && it.u8(19) and 1 == 1 }
        } catch (e: L2tpException) {
            throw L2tpException("The L2TP server rejected the shared key")
        }
        val (plain6, iv6) = decrypted(reply6, iv5)
        val payloads6 = parse(plain6, reply6.u8(16))
        val idr = payloads6.firstOrNull { it.type == PAYLOAD_ID }?.body ?: throw L2tpException("The L2TP shared key is wrong")
        val hashR = payloads6.firstOrNull { it.type == PAYLOAD_HASH }?.body
        if (hashR == null || !hashR.contentEquals(prf(skeyid, gxr, gxi, responderCookie, initiatorCookie, sa, idr))) {
            throw L2tpException("The L2TP shared key is wrong")
        }
        phase1Iv = iv6
    }

    private fun quickMode(): EspSa {
        val messageId = secureRandom.nextInt() or 1
        val inSpi = (secureRandom.nextInt() and 0x7fffffff) or 0x1000
        val sa = phase2Sa(inSpi)
        val ni = randomBytes(32)
        val local = localAddress.address
        val remote = server.address
        val rest = chain(
            PAYLOAD_SA to sa,
            PAYLOAD_NONCE to ni,
            PAYLOAD_ID to Bytes().u8(1).u8(17).u16(1701).bytes(local).build(),
            PAYLOAD_ID to Bytes().u8(1).u8(17).u16(1701).bytes(remote).build(),
            PAYLOAD_NATOA to Bytes().u8(1).u8(0).u16(0).bytes(local).build(),
            PAYLOAD_NATOA to Bytes().u8(1).u8(0).u16(0).bytes(remote).build()
        )
        val hash1 = prf(skeyidA, u32Bytes(messageId), rest)
        val plain1 = Bytes().u8(PAYLOAD_SA).u8(0).u16(hash1.size + 4).bytes(hash1).bytes(rest).build()
        val (first, iv1) = encrypted(PAYLOAD_HASH, EXCHANGE_QUICK, messageId, plain1, phase2Iv(messageId))
        val reply = exchange(first, NAT_T_PORT) { it.u8(18) == EXCHANGE_QUICK && it.u32(20) == messageId }
        val (plain2, iv2) = decrypted(reply, iv1)
        val payloads = parse(plain2, reply.u8(16))
        val hash2 = payloads.firstOrNull()?.takeIf { it.type == PAYLOAD_HASH } ?: throw L2tpException("Bad IKE quick mode reply")
        val expected = prf(skeyidA, u32Bytes(messageId), ni, plain2.copyOfRange(hash2.end, payloads.last().end))
        if (!expected.contentEquals(hash2.body)) throw L2tpException("Bad IKE quick mode reply")
        val nr = payloads.first { it.type == PAYLOAD_NONCE }.body
        val (espProposal, outSpi) = selectEspProposal(payloads.first { it.type == PAYLOAD_SA }.body)
        log("ESP proposal: transform ${espProposal.transform}/${espProposal.keyBits}, auth ${espProposal.auth}")

        val hash3 = prf(skeyidA, byteArrayOf(0), u32Bytes(messageId), ni, nr)
        val (third, _) = encrypted(PAYLOAD_HASH, EXCHANGE_QUICK, messageId, chain(PAYLOAD_HASH to hash3), iv2)
        send(third, NAT_T_PORT)

        val keySize = espProposal.encryptionKeyBytes + espProposal.authKeyBytes
        val inKeys = keymat(inSpi, ni, nr, keySize)
        val outKeys = keymat(outSpi, ni, nr, keySize)
        val split = espProposal.encryptionKeyBytes
        return EspSa(
            espProposal, outSpi, inSpi,
            outKeys.copyOfRange(0, split), outKeys.copyOfRange(split, keySize),
            inKeys.copyOfRange(0, split), inKeys.copyOfRange(split, keySize)
        )
    }

    private fun phase1Sa(): ByteArray {
        val transforms = IKE_PROPOSALS.mapIndexed { index, p ->
            val attributes = Bytes().attr(1, p.encryption)
            if (p.encryption == 7) attributes.attr(14, p.keyBits)
            attributes.attr(2, p.hash).attr(3, 1).attr(4, p.group.id).attr(11, 1).longAttr(12, 86400)
            Bytes().u8(index + 1).u8(1).u16(0).bytes(attributes.build()).build()
        }
        val proposalBody = Bytes().u8(1).u8(1).u8(0).u8(transforms.size).bytes(chainTransforms(transforms)).build()
        return Bytes().u32(1).u32(1).u8(0).u8(0).u16(proposalBody.size + 4).bytes(proposalBody).build()
    }

    private fun phase2Sa(spi: Int): ByteArray {
        val transforms = ESP_PROPOSALS.mapIndexed { index, p ->
            val attributes = Bytes().attr(1, 1).attr(2, 43200).attr(4, 4).attr(5, p.auth)
            if (p.transform == 12) attributes.attr(6, p.keyBits)
            Bytes().u8(index + 1).u8(p.transform).u16(0).bytes(attributes.build()).build()
        }
        val proposalBody = Bytes().u8(1).u8(3).u8(4).u8(transforms.size).u32(spi).bytes(chainTransforms(transforms)).build()
        return Bytes().u32(1).u32(1).u8(0).u8(0).u16(proposalBody.size + 4).bytes(proposalBody).build()
    }

    private fun chainTransforms(transforms: List<ByteArray>): ByteArray {
        val out = Bytes()
        transforms.forEachIndexed { index, body ->
            out.u8(if (index + 1 < transforms.size) 3 else 0).u8(0).u16(body.size + 4).bytes(body)
        }
        return out.build()
    }

    private fun firstTransform(saBody: ByteArray): Pair<ByteArray, Map<Int, Int>> {
        val proposalStart = 8
        val spiSize = saBody.u8(proposalStart + 6)
        val spi = saBody.copyOfRange(proposalStart + 8, proposalStart + 8 + spiSize)
        val transformStart = proposalStart + 8 + spiSize
        val transformLength = saBody.u16(transformStart + 2)
        val body = saBody.copyOfRange(transformStart + 4, transformStart + transformLength)
        val attributes = mutableMapOf(0 to body.u8(1))
        var offset = 4
        while (offset + 4 <= body.size) {
            val type = body.u16(offset)
            if (type and 0x8000 != 0) {
                attributes[type and 0x7fff] = body.u16(offset + 2)
                offset += 4
            } else {
                val length = body.u16(offset + 2)
                if (length == 4) attributes[type] = body.u32(offset + 4)
                offset += 4 + length
            }
        }
        return spi to attributes
    }

    private fun selectIkeProposal(saBody: ByteArray): IkeProposal {
        val (_, attributes) = firstTransform(saBody)
        return IKE_PROPOSALS.firstOrNull {
            it.encryption == attributes[1] && it.hash == attributes[2] && it.group.id == attributes[4] &&
                (it.encryption != 7 || it.keyBits == attributes[14])
        } ?: throw L2tpException("The L2TP server chose unsupported IKE settings")
    }

    private fun selectEspProposal(saBody: ByteArray): Pair<EspProposal, Int> {
        val (spi, attributes) = firstTransform(saBody)
        val selected = ESP_PROPOSALS.firstOrNull {
            it.transform == attributes[0] && it.auth == attributes[5] && (it.transform != 12 || it.keyBits == attributes[6])
        } ?: throw L2tpException("The L2TP server chose unsupported ESP settings")
        return selected to spi.u32(0)
    }

    private fun keymat(spi: Int, ni: ByteArray, nr: ByteArray, size: Int): ByteArray {
        val seed = byteArrayOf(3) + u32Bytes(spi) + ni + nr
        var block = prf(skeyidD, seed)
        var out = block
        while (out.size < size) {
            block = prf(skeyidD, block, seed)
            out += block
        }
        return out.copyOf(size)
    }

    private fun expandKey(skeyidE: ByteArray, size: Int): ByteArray {
        if (skeyidE.size >= size) return skeyidE.copyOf(size)
        var block = prf(skeyidE, byteArrayOf(0))
        var out = block
        while (out.size < size) {
            block = prf(skeyidE, block)
            out += block
        }
        return out.copyOf(size)
    }

    private fun prf(key: ByteArray, vararg parts: ByteArray) = hmac(proposal.mac, key, *parts)

    private fun phase2Iv(messageId: Int) = digest(proposal.digest, phase1Iv, u32Bytes(messageId)).copyOf(proposal.cipher.blockSize)

    private fun header(next: Int, exchange: Int, flags: Int, messageId: Int, payloadLength: Int): ByteArray =
        Bytes().bytes(initiatorCookie).bytes(responderCookie).u8(next).u8(0x10).u8(exchange).u8(flags)
            .u32(messageId).u32(28 + payloadLength).build()

    private fun chain(vararg payloads: Pair<Int, ByteArray>): ByteArray {
        val out = Bytes()
        payloads.forEachIndexed { index, (_, body) ->
            out.u8(if (index + 1 < payloads.size) payloads[index + 1].first else 0).u8(0).u16(body.size + 4).bytes(body)
        }
        return out.build()
    }

    private fun parse(data: ByteArray, first: Int): List<Payload> {
        val payloads = mutableListOf<Payload>()
        var type = first
        var offset = 0
        while (type != 0 && offset + 4 <= data.size) {
            val length = data.u16(offset + 2)
            if (length < 4 || offset + length > data.size) throw L2tpException("Bad IKE message")
            payloads += Payload(type, data.copyOfRange(offset + 4, offset + length), offset, offset + length)
            type = data.u8(offset)
            offset += length
        }
        return payloads
    }

    private fun encrypted(first: Int, exchange: Int, messageId: Int, plain: ByteArray, iv: ByteArray): Pair<ByteArray, ByteArray> {
        val blockSize = proposal.cipher.blockSize
        val padded = plain.copyOf((plain.size + blockSize - 1) / blockSize * blockSize)
        val cipherText = proposal.cipher.encrypt(encryptionKey, iv, padded)
        return (header(first, exchange, 1, messageId, cipherText.size) + cipherText) to
            cipherText.copyOfRange(cipherText.size - blockSize, cipherText.size)
    }

    private fun decrypted(message: ByteArray, iv: ByteArray): Pair<ByteArray, ByteArray> {
        val blockSize = proposal.cipher.blockSize
        val end = minOf(message.size, message.u32(24))
        val length = end - 28
        if (length <= 0 || length % blockSize != 0) throw L2tpException("Bad encrypted IKE message")
        return proposal.cipher.decrypt(encryptionKey, iv, message, 28, length) to message.copyOfRange(end - blockSize, end)
    }

    private fun send(message: ByteArray, port: Int) {
        val data = if (port == NAT_T_PORT) ByteArray(4) + message else message
        socket.send(DatagramPacket(data, data.size, server, port))
    }

    private fun exchange(message: ByteArray, port: Int, accept: (ByteArray) -> Boolean): ByteArray {
        val buffer = ByteArray(65535)
        repeat(4) {
            send(message, port)
            val deadline = System.currentTimeMillis() + 3000
            while (true) {
                val left = deadline - System.currentTimeMillis()
                if (left <= 0) break
                socket.soTimeout = left.toInt()
                val packet = DatagramPacket(buffer, buffer.size)
                try {
                    socket.receive(packet)
                } catch (e: SocketTimeoutException) {
                    break
                }
                if (packet.address != server) continue
                var data = buffer.copyOfRange(0, packet.length)
                if (packet.port == NAT_T_PORT) {
                    if (data.size < 4 || data.u32(0) != 0) continue
                    data = data.copyOfRange(4, data.size)
                }
                if (isOwnMessage(data) && accept(data)) return data
            }
        }
        throw L2tpException("The L2TP server did not answer")
    }
}
