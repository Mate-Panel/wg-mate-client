package org.amnezia.vpn.protocol

private const val STALL_BYTES = 2000L
private const val STALL_MSECS = 15_000L

class StallDetector {
    private var lastRxBytes = -1L
    private var txBytesAtLastRx = 0L
    private var stalledSince = -1L

    fun isStalled(statistics: Statistics, nowMsecs: Long): Boolean {
        if (statistics.rxBytes != lastRxBytes) {
            lastRxBytes = statistics.rxBytes
            txBytesAtLastRx = statistics.txBytes
            stalledSince = -1L
            return false
        }
        if (statistics.txBytes - txBytesAtLastRx < STALL_BYTES) return false
        if (stalledSince < 0) stalledSince = nowMsecs
        return nowMsecs - stalledSince >= STALL_MSECS
    }
}
