package org.amnezia.vpn.protocol.l2tp

import java.util.concurrent.atomic.AtomicInteger
import javax.crypto.Cipher
import javax.crypto.Mac
import javax.crypto.spec.IvParameterSpec
import javax.crypto.spec.SecretKeySpec

private const val L2TP_PORT = 1701
private const val UDP = 17

internal class Esp(private val sa: EspSa) {
    private val sequence = AtomicInteger(0)
    private val blockSize = sa.proposal.cipher.blockSize
    private val icvBytes = sa.proposal.icvBytes
    private val transformation = if (sa.proposal.transform == 12) "AES/CBC/NoPadding" else "DESede/CBC/NoPadding"
    private val keyAlgorithm = if (sa.proposal.transform == 12) "AES" else "DESede"
    private val outKey = SecretKeySpec(sa.outEncryptionKey, keyAlgorithm)
    private val inKey = SecretKeySpec(sa.inEncryptionKey, keyAlgorithm)
    private val outMac = Mac.getInstance(sa.proposal.mac).apply { init(SecretKeySpec(sa.outAuthKey, sa.proposal.mac)) }
    private val inMac = Mac.getInstance(sa.proposal.mac).apply { init(SecretKeySpec(sa.inAuthKey, sa.proposal.mac)) }
    private val outCipher = Cipher.getInstance(transformation)
    private val inCipher = Cipher.getInstance(transformation)
    private val iv = ByteArray(blockSize)
    val payloadOffset = 8 + blockSize + 8

    @Synchronized
    fun seal(head: ByteArray, body: ByteArray, offset: Int, length: Int): ByteArray {
        val start = 8 + blockSize
        val innerLength = 8 + head.size + length
        val padLength = (blockSize - (innerLength + 2) % blockSize) % blockSize
        val plainLength = innerLength + padLength + 2
        val packet = ByteArray(start + plainLength + icvBytes)
        packet.putU32(0, sa.outSpi)
        packet.putU32(4, sequence.incrementAndGet())
        secureRandom.nextBytes(iv)
        System.arraycopy(iv, 0, packet, 8, blockSize)
        packet[start] = (L2TP_PORT ushr 8).toByte()
        packet[start + 1] = L2TP_PORT.toByte()
        packet[start + 2] = (L2TP_PORT ushr 8).toByte()
        packet[start + 3] = L2TP_PORT.toByte()
        packet[start + 4] = (innerLength ushr 8).toByte()
        packet[start + 5] = innerLength.toByte()
        System.arraycopy(head, 0, packet, start + 8, head.size)
        System.arraycopy(body, offset, packet, start + 8 + head.size, length)
        for (i in 0 until padLength) packet[start + innerLength + i] = (i + 1).toByte()
        packet[start + plainLength - 2] = padLength.toByte()
        packet[start + plainLength - 1] = UDP.toByte()
        outCipher.init(Cipher.ENCRYPT_MODE, outKey, IvParameterSpec(iv))
        outCipher.doFinal(packet, start, plainLength, packet, start)
        outMac.update(packet, 0, start + plainLength)
        System.arraycopy(outMac.doFinal(), 0, packet, start + plainLength, icvBytes)
        return packet
    }

    fun open(packet: ByteArray, length: Int): Int {
        val start = 8 + blockSize
        val cipherLength = length - start - icvBytes
        if (cipherLength <= 0 || cipherLength % blockSize != 0 || packet.u32(0) != sa.inSpi) return -1
        inMac.update(packet, 0, length - icvBytes)
        val icv = inMac.doFinal()
        var difference = 0
        for (i in 0 until icvBytes) difference = difference or (icv[i].toInt() xor packet[start + cipherLength + i].toInt())
        if (difference != 0) return -1
        inCipher.init(Cipher.DECRYPT_MODE, inKey, IvParameterSpec(packet, 8, blockSize))
        inCipher.doFinal(packet, start, cipherLength, packet, start)
        val end = start + cipherLength
        val padLength = packet.u8(end - 2)
        if (packet.u8(end - 1) != UDP || cipherLength - 2 - padLength < 8) return -1
        return end - 2 - padLength
    }
}
