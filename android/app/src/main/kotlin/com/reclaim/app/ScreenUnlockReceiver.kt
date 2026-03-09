package com.reclaim.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class ScreenUnlockReceiver : BroadcastReceiver() {

    private val unlockTimestamps = mutableListOf<Long>()
    private val screenOffTimestamps = mutableListOf<Long>()
    private val maxEntries = 50
    private var lastUnlockTime: Long = 0
    private var lastScreenOffTime: Long = 0

    override fun onReceive(context: Context, intent: Intent) {
        val now = System.currentTimeMillis()

        when (intent.action) {
            Intent.ACTION_USER_PRESENT -> {
                unlockTimestamps.add(now)
                lastUnlockTime = now
                trimList(unlockTimestamps)
                android.util.Log.d("Reclaim", "Screen unlocked")
            }

            Intent.ACTION_SCREEN_OFF -> {
                screenOffTimestamps.add(now)
                lastScreenOffTime = now
                trimList(screenOffTimestamps)
                android.util.Log.d("Reclaim", "Screen off")
            }
        }
    }

    fun getLastUnlockTime(): Long = lastUnlockTime

    fun getLastScreenOffTime(): Long = lastScreenOffTime

    fun getUnlocksInWindow(now: Long, windowMs: Long): Int {
        val cutoff = now - windowMs
        return unlockTimestamps.count { it >= cutoff }
    }

    fun getRecentSessions(now: Long, windowMs: Long): List<Long> {
        val cutoff = now - windowMs
        val recentUnlocks = unlockTimestamps.filter { it >= cutoff }.sorted()
        val recentScreenOffs = screenOffTimestamps.filter { it >= cutoff }.sorted()

        val sessions = mutableListOf<Long>()
        for (unlock in recentUnlocks) {
            val nextOff = recentScreenOffs.firstOrNull { it > unlock }
            if (nextOff != null) {
                sessions.add(nextOff - unlock)
            }
        }
        return sessions
    }

    private fun trimList(list: MutableList<Long>) {
        while (list.size > maxEntries) {
            list.removeAt(0)
        }
    }
}