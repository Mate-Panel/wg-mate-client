package org.amnezia.vpn.protocol.l2tp

import java.security.MessageDigest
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
    private val transformation = if (sa.proposal.transform == 12) "AES/CBC/NoPadding" else "DESede/CBC/NoPadding"
    private val keyAlgorithm = if (sa.proposal.transform == 12) "AES" else "DESede"
    private val outKey = SecretKeySpec(sa.outEncryptionKey, keyAlgorithm)
    private val inKey = SecretKeySpec(sa.inEncryptionKey, keyAlgorithm)
    private val outMac = Mac.getInstance(sa.proposal.mac).apply { init(SecretKeySpec(sa.outAuthKey, sa.proposal.mac)) }
    private val inMac = Mac.getInstance(sa.proposal.mac).apply { init(SecretKeySpec(sa.inAuthKey, sa.proposal.mac)) }
    private val outCipher = Cipher.getInstance(transformation)
    private val inCipher = Cipher.getInstance(transformation)

    @Synchronized
    fun seal(l2tp: ByteArray): ByteArray {
        val innerLength = 8 + l2tp.size
        val padLength = (blockSize - (innerLength + 2) % blockSize) % blockSize
        val plain = ByteArray(innerLength + padLength + 2)
        plain[0] = (L2TP_PORT ushr 8).toByte()
        plain[1] = L2TP_PORT.toByte()
        plain[2] = (L2TP_PORT ushr 8).toByte()
        plain[3] = L2TP_PORT.toByte()
        plain[4] = (innerLength ushr 8).toByte()
        plain[5] = innerLength.toByte()
        System.arraycopy(l2tp, 0, plain, 8, l2tp.size)
        for (i in 0 until padLength) plain[innerLength + i] = (i + 1).toByte()
        plain[plain.size - 2] = padLength.toByte()
        plain[plain.size - 1] = UDP.toByte()
        val iv = randomBytes(blockSize)
        outCipher.init(Cipher.ENCRYPT_MODE, outKey, IvParameterSpec(iv))
        val cipherText = outCipher.doFinal(plain)
        val header = Bytes().u32(sa.outSpi).u32(sequence.incrementAndGet()).build()
        outMac.update(header)
        outMac.update(iv)
        outMac.update(cipherText)
        val icv = outMac.doFinal()
        val packet = ByteArray(8 + blockSize + cipherText.size + sa.proposal.icvBytes)
        System.arraycopy(header, 0, packet, 0, 8)
        System.arraycopy(iv, 0, packet, 8, blockSize)
        System.arraycopy(cipherText, 0, packet, 8 + blockSize, cipherText.size)
        System.arraycopy(icv, 0, packet, 8 + blockSize + cipherText.size, sa.proposal.icvBytes)
        return packet
    }

    fun open(packet: ByteArray, length: Int): ByteArray? {
        val icvBytes = sa.proposal.icvBytes
        val cipherLength = length - 8 - blockSize - icvBytes
        if (cipherLength <= 0 || cipherLength % blockSize != 0 || packet.u32(0) != sa.inSpi) return null
        inMac.update(packet, 0, length - icvBytes)
        val icv = inMac.doFinal()
        if (!MessageDigest.isEqual(icv.copyOf(icvBytes), packet.copyOfRange(length - icvBytes, length))) return null
        inCipher.init(Cipher.DECRYPT_MODE, inKey, IvParameterSpec(packet, 8, blockSize))
        val plain = inCipher.doFinal(packet, 8 + blockSize, cipherLength)
        val padLength = plain.u8(plain.size - 2)
        if (plain.u8(plain.size - 1) != UDP || plain.size - 2 - padLength < 8) return null
        return plain.copyOfRange(8, plain.size - 2 - padLength)
    }
}
