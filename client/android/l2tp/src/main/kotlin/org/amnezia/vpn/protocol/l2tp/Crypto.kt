package org.amnezia.vpn.protocol.l2tp

import java.math.BigInteger
import java.security.MessageDigest
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.Mac
import javax.crypto.spec.IvParameterSpec
import javax.crypto.spec.SecretKeySpec

internal val secureRandom = SecureRandom()

internal fun randomBytes(size: Int): ByteArray = ByteArray(size).also(secureRandom::nextBytes)

internal fun hmac(algorithm: String, key: ByteArray, vararg parts: ByteArray): ByteArray =
    Mac.getInstance(algorithm).run {
        init(SecretKeySpec(key, algorithm))
        parts.forEach(::update)
        doFinal()
    }

internal fun digest(algorithm: String, vararg parts: ByteArray): ByteArray =
    MessageDigest.getInstance(algorithm).run {
        parts.forEach(::update)
        digest()
    }

internal class BlockCipher(private val transformation: String, private val keyAlgorithm: String, val blockSize: Int) {
    fun encrypt(key: ByteArray, iv: ByteArray, data: ByteArray): ByteArray =
        Cipher.getInstance(transformation).run {
            init(Cipher.ENCRYPT_MODE, SecretKeySpec(key, keyAlgorithm), IvParameterSpec(iv))
            doFinal(data)
        }

    fun decrypt(key: ByteArray, iv: ByteArray, data: ByteArray, offset: Int, length: Int): ByteArray =
        Cipher.getInstance(transformation).run {
            init(Cipher.DECRYPT_MODE, SecretKeySpec(key, keyAlgorithm), IvParameterSpec(iv))
            doFinal(data, offset, length)
        }
}

internal val AES_CBC = BlockCipher("AES/CBC/NoPadding", "AES", 16)
internal val TRIPLE_DES_CBC = BlockCipher("DESede/CBC/NoPadding", "DESede", 8)

internal class DhGroup(val id: Int, primeHex: String) {
    val prime = BigInteger(primeHex, 16)
    val size = (prime.bitLength() + 7) / 8

    fun publicKey(secret: BigInteger): ByteArray = unsigned(BigInteger.valueOf(2).modPow(secret, prime))

    fun sharedSecret(secret: BigInteger, peer: ByteArray): ByteArray = unsigned(BigInteger(1, peer).modPow(secret, prime))

    private fun unsigned(value: BigInteger): ByteArray {
        val bytes = value.toByteArray()
        val out = ByteArray(size)
        val length = minOf(bytes.size, size)
        System.arraycopy(bytes, bytes.size - length, out, size - length, length)
        return out
    }
}

private const val MODP_HEAD =
    "FFFFFFFFFFFFFFFFC90FDAA22168C234C4C6628B80DC1CD129024E088A67CC74020BBEA63B139B22514A08798E3404DDEF9519B3CD3A4" +
        "31B302B0A6DF25F14374FE1356D6D51C245E485B576625E7EC6F44C42E9A637ED6B0BFF5CB6F406B7EDEE386BFB5A899FA5AE9F24117" +
        "C4B1FE649286651ECE"

internal val MODP_1024 = DhGroup(2, MODP_HEAD + "65381FFFFFFFFFFFFFFFF")

internal val MODP_2048 = DhGroup(
    14,
    MODP_HEAD + "45B3DC2007CB8A163BF0598DA48361C55D39A69163FA8FD24CF5F83655D23DCA3AD961C62F356208552BB9ED529077096966D670C" +
        "354E4ABC9804F1746C08CA18217C32905E462E36CE3BE39E772C180E86039B2783A2EC07A28FB5C55DF06F4C52C9DE2BCBF6955817183" +
        "995497CEA956AE515D2261898FA051015728E5A8AACAA68FFFFFFFFFFFFFFFF"
)

internal fun md4(input: ByteArray): ByteArray {
    val padded = ByteArray(((input.size + 8) / 64 + 1) * 64)
    System.arraycopy(input, 0, padded, 0, input.size)
    padded[input.size] = 0x80.toByte()
    val bitLength = input.size.toLong() * 8
    for (i in 0 until 8) padded[padded.size - 8 + i] = (bitLength ushr (8 * i)).toByte()
    var a = 0x67452301
    var b = 0xefcdab89.toInt()
    var c = 0x98badcfe.toInt()
    var d = 0x10325476
    val x = IntArray(16)
    for (block in padded.indices step 64) {
        for (i in 0 until 16) {
            val o = block + i * 4
            x[i] = (padded[o].toInt() and 0xff) or ((padded[o + 1].toInt() and 0xff) shl 8) or
                ((padded[o + 2].toInt() and 0xff) shl 16) or ((padded[o + 3].toInt() and 0xff) shl 24)
        }
        val aa = a
        val bb = b
        val cc = c
        val dd = d
        fun f(x: Int, y: Int, z: Int) = (x and y) or (x.inv() and z)
        fun g(x: Int, y: Int, z: Int) = (x and y) or (x and z) or (y and z)
        fun h(x: Int, y: Int, z: Int) = x xor y xor z
        for (i in 0 until 16) {
            val s = intArrayOf(3, 7, 11, 19)[i % 4]
            val t = Integer.rotateLeft(a + f(b, c, d) + x[i], s)
            a = d; d = c; c = b; b = t
        }
        for (i in 0 until 16) {
            val s = intArrayOf(3, 5, 9, 13)[i % 4]
            val k = (i % 4) * 4 + i / 4
            val t = Integer.rotateLeft(a + g(b, c, d) + x[k] + 0x5a827999, s)
            a = d; d = c; c = b; b = t
        }
        val order = intArrayOf(0, 8, 4, 12, 2, 10, 6, 14, 1, 9, 5, 13, 3, 11, 7, 15)
        for (i in 0 until 16) {
            val s = intArrayOf(3, 9, 11, 15)[i % 4]
            val t = Integer.rotateLeft(a + h(b, c, d) + x[order[i]] + 0x6ed9eba1, s)
            a = d; d = c; c = b; b = t
        }
        a += aa; b += bb; c += cc; d += dd
    }
    val out = ByteArray(16)
    intArrayOf(a, b, c, d).forEachIndexed { index, value ->
        for (i in 0 until 4) out[index * 4 + i] = (value ushr (8 * i)).toByte()
    }
    return out
}

internal fun desEncrypt(key7: ByteArray, offset: Int, block: ByteArray): ByteArray {
    val k = ByteArray(7) { key7[offset + it] }
    val key = ByteArray(8)
    key[0] = k[0]
    for (i in 1 until 7) key[i] = (((k[i - 1].toInt() and 0xff) shl (8 - i)) or ((k[i].toInt() and 0xff) ushr i)).toByte()
    key[7] = ((k[6].toInt() and 0xff) shl 1).toByte()
    for (i in 0 until 8) {
        val bits = Integer.bitCount(key[i].toInt() and 0xfe)
        key[i] = ((key[i].toInt() and 0xfe) or (if (bits % 2 == 0) 1 else 0)).toByte()
    }
    return Cipher.getInstance("DES/ECB/NoPadding").run {
        init(Cipher.ENCRYPT_MODE, SecretKeySpec(key, "DES"))
        doFinal(block)
    }
}
