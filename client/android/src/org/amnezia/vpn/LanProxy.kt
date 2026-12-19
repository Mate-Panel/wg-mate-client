package org.amnezia.vpn

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import android.os.Process
import java.io.BufferedInputStream
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.net.Inet4Address
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.NetworkInterface
import java.net.ServerSocket
import java.net.Socket
import java.net.URI
import java.net.URISyntaxException
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Semaphore
import kotlin.concurrent.thread
import org.amnezia.vpn.util.Log

private const val TAG = "LanProxy"
private const val MAX_CLIENTS = 128
private const val MAX_HEADER_SIZE = 32 * 1024
private const val REQUEST_TIMEOUT_MSECS = 30_000
private const val CONNECT_TIMEOUT_MSECS = 15_000
private const val IDLE_TIMEOUT_MSECS = 300_000

private val NOT_LAN_INTERFACES = listOf("tun", "ppp", "rmnet", "ccmni", "lo", "dummy")
private val DROPPED_HEADERS = listOf("proxy-", "connection:", "keep-alive:")

class LanProxy(context: Context) {

    private val connectivityManager = context.getSystemService(ConnectivityManager::class.java)
    private val clients: MutableSet<Socket> = ConcurrentHashMap.newKeySet()
    private val slots = Semaphore(MAX_CLIENTS)
    private var server: ServerSocket? = null

    @Synchronized
    fun setEnabled(enabled: Boolean) {
        if (enabled == (server != null)) return
        if (enabled) start() else stop()
    }

    private fun start() {
        val socket = ServerSocket()
        try {
            socket.reuseAddress = true
            socket.bind(InetSocketAddress(PORT))
        } catch (e: IOException) {
            Log.e(TAG, "Failed to start: $e")
            socket.close()
            return
        }
        server = socket
        thread(name = TAG, isDaemon = true) { acceptClients(socket) }
        Log.d(TAG, "Started")
    }

    private fun stop() {
        server?.close()
        server = null
        clients.forEach(Socket::close)
        Log.d(TAG, "Stopped")
    }

    private fun acceptClients(socket: ServerSocket) {
        while (true) {
            val client = try {
                socket.accept()
            } catch (_: IOException) {
                return
            }
            if (!client.isFromLan() || !slots.tryAcquire()) {
                client.close()
                continue
            }
            clients += client
            thread(isDaemon = true) {
                try {
                    client.use(::serve)
                } catch (_: IOException) {
                } finally {
                    clients -= client
                    slots.release()
                }
            }
        }
    }

    private fun serve(client: Socket) {
        client.soTimeout = REQUEST_TIMEOUT_MSECS
        val input = BufferedInputStream(client.getInputStream())
        val output = client.getOutputStream()

        val lines = readHeader(input)?.split("\r\n") ?: return
        val request = lines.first().split(' ')
        val isTunnel = request.first() == "CONNECT"
        val uri = try {
            URI(if (isTunnel) "tunnel://${request[1]}" else request[1])
        } catch (_: URISyntaxException) {
            null
        } catch (_: IndexOutOfBoundsException) {
            null
        }
        val host = uri?.host
        if (host == null || uri.port > 65535) {
            output.reply("400 Bad Request")
            return
        }

        val remote = connect(host, if (uri.port > 0) uri.port else if (isTunnel) 443 else 80)
        if (remote == null) {
            output.reply("502 Bad Gateway")
            return
        }
        remote.use {
            client.soTimeout = IDLE_TIMEOUT_MSECS
            remote.soTimeout = IDLE_TIMEOUT_MSECS
            if (isTunnel) {
                output.reply("200 Connection established")
            } else {
                val path = uri.rawPath.ifEmpty { "/" } + (uri.rawQuery?.let { "?$it" } ?: "")
                val headers = lines.drop(1).filter { line ->
                    line.isNotEmpty() && DROPPED_HEADERS.none { line.startsWith(it, ignoreCase = true) }
                }
                val head = listOf("${request[0]} $path HTTP/1.1") + headers + "Connection: close"
                remote.getOutputStream().write((head.joinToString("\r\n") + "\r\n\r\n").toByteArray(Charsets.ISO_8859_1))
            }
            thread(isDaemon = true) {
                try {
                    input.copyTo(remote.getOutputStream())
                    remote.shutdownOutput()
                } catch (_: IOException) {
                    remote.close()
                }
            }
            remote.getInputStream().copyTo(output)
        }
    }

    private fun readHeader(input: InputStream): String? {
        val header = ByteArrayOutputStream()
        var matched = 0
        while (matched < 4) {
            val byte = input.read()
            if (byte < 0 || header.size() >= MAX_HEADER_SIZE) return null
            header.write(byte)
            matched = when {
                byte == "\r\n\r\n"[matched].code -> matched + 1
                byte == '\r'.code -> 1
                else -> 0
            }
        }
        return header.toString(Charsets.ISO_8859_1.name()).trimEnd()
    }

    private fun connect(host: String, port: Int): Socket? {
        val network = vpnNetwork() ?: return null
        val addresses = try {
            network.getAllByName(host.trim('[', ']'))
        } catch (_: IOException) {
            return null
        }
        for (address in addresses.filterNot { it.isLocal() }) {
            val socket = Socket()
            try {
                network.bindSocket(socket)
                socket.connect(InetSocketAddress(address, port), CONNECT_TIMEOUT_MSECS)
                return socket
            } catch (_: IOException) {
                socket.close()
            }
        }
        return null
    }

    @Suppress("DEPRECATION")
    private fun vpnNetwork(): Network? = connectivityManager.allNetworks.firstOrNull {
        val capabilities = connectivityManager.getNetworkCapabilities(it)
        capabilities != null
            && capabilities.hasTransport(NetworkCapabilities.TRANSPORT_VPN)
            && (Build.VERSION.SDK_INT < Build.VERSION_CODES.R || capabilities.ownerUid == Process.myUid())
    }

    private fun Socket.isFromLan(): Boolean =
        (inetAddress.isSiteLocalAddress || inetAddress.isLinkLocalAddress)
            && NetworkInterface.getByInetAddress(localAddress)?.isLan() == true

    private fun InetAddress.isLocal(): Boolean =
        isAnyLocalAddress || isLoopbackAddress || isLinkLocalAddress || isSiteLocalAddress || isMulticastAddress
            || (address.size == 16 && address[0].toInt() and 0xFE == 0xFC)

    private fun OutputStream.reply(status: String) = write("HTTP/1.1 $status\r\n\r\n".toByteArray())

    companion object {
        const val PORT = 8899

        fun addresses(): List<String> = try {
            NetworkInterface.getNetworkInterfaces().asSequence()
                .filter { it.isUp && it.isLan() }
                .flatMap { it.inetAddresses.asSequence() }
                .filter { it is Inet4Address && it.isSiteLocalAddress }
                .mapNotNull { it.hostAddress }
                .toList()
        } catch (_: IOException) {
            emptyList()
        }

        private fun NetworkInterface.isLan(): Boolean = NOT_LAN_INTERFACES.none { name.startsWith(it) }
    }
}
