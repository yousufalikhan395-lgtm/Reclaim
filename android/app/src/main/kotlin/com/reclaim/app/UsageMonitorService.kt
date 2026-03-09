package com.reclaim.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import androidx.core.app.NotificationCompat
import org.json.JSONArray

class UsageMonitorService : Service() {

    companion object {
        var isRunning = false
        var instance: UsageMonitorService? = null
        private const val CHANNEL_ID = "reclaim_monitor"
        private const val NOTIFICATION_ID = 1001
        private const val POLL_INTERVAL_MS = 3000L
    }

    data class AppConfig(
        val packageName: String,
        val usageThresholdMinutes: Int = 8,
        val gracePeriodSeconds: Int = 30,
        val vibrationEnabled: Boolean = true
    )

    private lateinit var handler: Handler
    private var monitoredApps: List<String> = listOf()
    private var appConfigsMap: MutableMap<String, AppConfig> = mutableMapOf()
    private var snoozeDurationMs: Long = 10 * 60 * 1000L
    private var taskTimerDurationMs: Long = 15 * 60 * 1000L
    private var intentionalPauseDurationMs: Long = 45 * 60 * 1000L
    private var globalVibrationEnabled: Boolean = true

    private var isSnoozed = false
    private var snoozeUntil: Long = 0
    private var isPausedIntentional = false
    private var intentionalPauseUntil: Long = 0
    private var isTaskTimerRunning = false
    private var taskTimerEndTime: Long = 0

    private var lastInterruptionTime: Long = 0
    private val minInterruptionInterval = 30_000L

    // Foreground tracking — persists between polls
    private var currentForegroundApp: String? = null
    private var currentAppForegroundSince: Long = 0
    private var lastEventQueryTime: Long = 0

    private var wakeLock: PowerManager.WakeLock? = null
    private var unlockReceiver: ScreenUnlockReceiver? = null

    private val pollRunnable = object : Runnable {
        override fun run() {
            checkUsage()
            if (isRunning) {
                handler.postDelayed(this, POLL_INTERVAL_MS)
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        instance = this
        handler = Handler(Looper.getMainLooper())
        createNotificationChannel()

        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "reclaim:monitor")
        wakeLock?.acquire()

        unlockReceiver = ScreenUnlockReceiver()
        val filter = android.content.IntentFilter().apply {
            addAction(Intent.ACTION_USER_PRESENT)
            addAction(Intent.ACTION_SCREEN_OFF)
        }
        registerReceiver(unlockReceiver, filter)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        intent?.let {
            monitoredApps = it.getStringArrayListExtra("appPackages") ?: listOf()
            snoozeDurationMs = (it.getIntExtra("snoozeDurationMinutes", 10) * 60 * 1000).toLong()
            taskTimerDurationMs = (it.getIntExtra("taskTimerDurationMinutes", 15) * 60 * 1000).toLong()
            intentionalPauseDurationMs = (it.getIntExtra("intentionalPauseDurationMinutes", 45) * 60 * 1000).toLong()
            globalVibrationEnabled = it.getBooleanExtra("globalVibrationEnabled", true)

            val configsJson = it.getStringExtra("appConfigsJson")
            if (configsJson != null && configsJson.isNotEmpty()) {
                try {
                    val arr = JSONArray(configsJson)
                    appConfigsMap.clear()
                    for (i in 0 until arr.length()) {
                        val obj = arr.getJSONObject(i)
                        val pkg = obj.optString("packageName", "")
                        if (pkg.isNotEmpty()) {
                            appConfigsMap[pkg] = AppConfig(
                                packageName = pkg,
                                usageThresholdMinutes = obj.optInt("usageThresholdMinutes", 8),
                                gracePeriodSeconds = obj.optInt("gracePeriodSeconds", 30),
                                vibrationEnabled = obj.optBoolean("vibrationEnabled", true)
                            )
                        }
                    }
                    android.util.Log.d("Reclaim", "Loaded ${appConfigsMap.size} app configs")
                    for ((pkg, config) in appConfigsMap) {
                        android.util.Log.d("Reclaim", "  $pkg: threshold=${config.usageThresholdMinutes}m, grace=${config.gracePeriodSeconds}s, vibrate=${config.vibrationEnabled}")
                    }
                } catch (e: Exception) {
                    android.util.Log.e("Reclaim", "Failed to parse app configs: ${e.message}")
                }
            }
        }

        startForeground(NOTIFICATION_ID, buildNotification())
        isRunning = true

        // Initialize tracking
        currentForegroundApp = null
        currentAppForegroundSince = 0
        lastEventQueryTime = System.currentTimeMillis() - 60_000L // Start by looking back 1 minute

        handler.removeCallbacks(pollRunnable)
        handler.post(pollRunnable)

        android.util.Log.d("Reclaim", "Service started. Monitoring ${monitoredApps.size} apps")

        return START_STICKY
    }

    override fun onDestroy() {
        super.onDestroy()
        isRunning = false
        instance = null
        handler.removeCallbacks(pollRunnable)
        wakeLock?.let {
            if (it.isHeld) it.release()
        }
        unlockReceiver?.let {
            try {
                unregisterReceiver(it)
            } catch (_: Exception) {
            }
        }
        android.util.Log.d("Reclaim", "Service destroyed")
    }

    override fun onBind(intent: Intent?): IBinder? = null

    fun resetAllTimers() {
        isSnoozed = false
        snoozeUntil = 0
        isPausedIntentional = false
        intentionalPauseUntil = 0
        isTaskTimerRunning = false
        taskTimerEndTime = 0
        lastInterruptionTime = 0
        currentForegroundApp = null
        currentAppForegroundSince = 0
        android.util.Log.d("Reclaim", "All timers reset")
    }

    fun getTimerStates(): Map<String, Any> {
        val now = System.currentTimeMillis()
        return mapOf(
            "isSnoozed" to (isSnoozed && now < snoozeUntil),
            "snoozeRemainingMs" to if (isSnoozed && now < snoozeUntil) (snoozeUntil - now) else 0L,
            "isTaskTimerRunning" to (isTaskTimerRunning && now < taskTimerEndTime),
            "taskTimerRemainingMs" to if (isTaskTimerRunning && now < taskTimerEndTime) (taskTimerEndTime - now) else 0L,
            "isPausedIntentional" to (isPausedIntentional && now < intentionalPauseUntil),
            "intentionalPauseRemainingMs" to if (isPausedIntentional && now < intentionalPauseUntil) (intentionalPauseUntil - now) else 0L
        )
    }

    fun triggerTestInterruption() {
        android.util.Log.d("Reclaim", "Test interruption triggered")
        doVibrate(null)
        showInterruptionScreen()
    }

    private fun checkUsage() {
        val now = System.currentTimeMillis()

        // Check snooze
        if (isSnoozed) {
            if (now < snoozeUntil) return
            isSnoozed = false
            android.util.Log.d("Reclaim", "Snooze expired")
        }

        // Check intentional pause
        if (isPausedIntentional) {
            if (now < intentionalPauseUntil) return
            isPausedIntentional = false
            android.util.Log.d("Reclaim", "Intentional pause expired")
        }

        // Check task timer
        if (isTaskTimerRunning) {
            if (now >= taskTimerEndTime) {
                isTaskTimerRunning = false
                android.util.Log.d("Reclaim", "Task timer ended, showing check-in")
                showCheckInScreen()
            }
            return
        }

        // Rate limit interruptions
        if (now - lastInterruptionTime < minInterruptionInterval) return

        // Update foreground app state by processing new events
        updateForegroundState(now)

        val foregroundApp = currentForegroundApp

        // Nothing in foreground or not a monitored app
        if (foregroundApp == null || !monitoredApps.contains(foregroundApp)) {
            return
        }

        // Get config for this app
        val config = appConfigsMap[foregroundApp] ?: AppConfig(packageName = foregroundApp)

        // Check grace period after unlock
        val receiver = unlockReceiver
        if (receiver != null) {
            val lastUnlock = receiver.getLastUnlockTime()
            if (lastUnlock > 0) {
                val graceMs = config.gracePeriodSeconds * 1000L
                val timeSinceUnlock = now - lastUnlock
                if (timeSinceUnlock < graceMs) {
                    return
                }
            }
        }

        // Check Trigger A: Continuous usage threshold
        if (currentAppForegroundSince > 0) {
            val continuousMs = now - currentAppForegroundSince
            val thresholdMs = config.usageThresholdMinutes * 60 * 1000L

            if (continuousMs >= thresholdMs) {
                android.util.Log.d("Reclaim", "THRESHOLD HIT for $foregroundApp: ${continuousMs / 1000}s >= ${thresholdMs / 1000}s (${config.usageThresholdMinutes}m)")
                doVibrate(config)
                showInterruptionScreen()
                lastInterruptionTime = now
                // Reset so it doesn't re-trigger immediately, but keep tracking
                currentAppForegroundSince = now
                return
            } else {
                // Log progress every ~15 seconds
                val elapsed = continuousMs / 1000
                if (elapsed > 0 && elapsed % 15 == 0L) {
                    android.util.Log.d("Reclaim", "Tracking $foregroundApp: ${elapsed}s / ${thresholdMs / 1000}s")
                }
            }
        }

        // Check Trigger B: Micro unlock pattern
        if (checkMicroUnlockPattern(now)) {
            android.util.Log.d("Reclaim", "Micro unlock pattern detected")
            doVibrate(config)
            showInterruptionScreen()
            lastInterruptionTime = now
        }
    }

    /**
     * Process UsageEvents since last check to update foreground app state.
     * Key insight: we DON'T reset to null if there are no new events —
     * the app stays in foreground until we see a MOVE_TO_BACKGROUND event.
     */
    private fun updateForegroundState(now: Long) {
        try {
            val usageStatsManager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager

            // Query events since last check, with a minimum window of 5 seconds
            val queryStart = maxOf(lastEventQueryTime - 1000, now - 60_000L)
            val usageEvents = usageStatsManager.queryEvents(queryStart, now)

            val event = UsageEvents.Event()
            var hasEvents = false

            while (usageEvents.hasNextEvent()) {
                usageEvents.getNextEvent(event)
                hasEvents = true

                val eventTime = event.timeStamp
                val eventPkg = event.packageName

                when (event.eventType) {
                    // App moved to foreground
                    UsageEvents.Event.MOVE_TO_FOREGROUND,
                    1 -> {  // ACTIVITY_RESUMED on some API levels
                        if (eventPkg != currentForegroundApp) {
                            val oldApp = currentForegroundApp
                            currentForegroundApp = eventPkg
                            currentAppForegroundSince = eventTime
                            if (oldApp != eventPkg) {
                                android.util.Log.d("Reclaim", "FG: $oldApp -> $eventPkg")
                            }
                        }
                    }

                    // App moved to background
                    UsageEvents.Event.MOVE_TO_BACKGROUND,
                    2 -> {  // ACTIVITY_PAUSED on some API levels
                        if (eventPkg == currentForegroundApp) {
                            android.util.Log.d("Reclaim", "BG: $eventPkg")
                            currentForegroundApp = null
                            currentAppForegroundSince = 0
                        }
                    }
                }
            }

            // Update the query timestamp for next poll
            lastEventQueryTime = now

            // If screen is off, reset foreground tracking
            val receiver = unlockReceiver
            if (receiver != null) {
                val lastScreenOff = receiver.getLastScreenOffTime()
                if (lastScreenOff > 0 && currentAppForegroundSince > 0 && lastScreenOff > currentAppForegroundSince) {
                    // Screen turned off after app came to foreground — app is no longer visible
                    val lastUnlock = receiver.getLastUnlockTime()
                    if (lastUnlock < lastScreenOff) {
                        // Screen is currently off
                        android.util.Log.d("Reclaim", "Screen off, clearing foreground: $currentForegroundApp")
                        currentForegroundApp = null
                        currentAppForegroundSince = 0
                    }
                }
            }

        } catch (e: Exception) {
            android.util.Log.e("Reclaim", "Error querying usage events: ${e.message}")
        }
    }

    private fun checkMicroUnlockPattern(now: Long): Boolean {
        val receiver = unlockReceiver ?: return false
        val windowMs = 15 * 60 * 1000L
        val recentUnlocks = receiver.getUnlocksInWindow(now, windowMs)

        if (recentUnlocks >= 5) {
            val sessions = receiver.getRecentSessions(now, windowMs)
            val shortSessions = sessions.count { it < 90_000L }
            if (shortSessions >= 3) {
                android.util.Log.d("Reclaim", "Micro unlock: $recentUnlocks unlocks, $shortSessions short sessions")
                return true
            }
        }
        return false
    }

    private fun doVibrate(config: AppConfig?) {
        val shouldVibrate = if (config != null) {
            config.vibrationEnabled && globalVibrationEnabled
        } else {
            globalVibrationEnabled
        }

        if (!shouldVibrate) return

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                val vibrator = vm.defaultVibrator
                vibrator.vibrate(
                    VibrationEffect.createOneShot(200, VibrationEffect.DEFAULT_AMPLITUDE)
                )
            } else {
                @Suppress("DEPRECATION")
                val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    vibrator.vibrate(
                        VibrationEffect.createOneShot(200, VibrationEffect.DEFAULT_AMPLITUDE)
                    )
                } else {
                    @Suppress("DEPRECATION")
                    vibrator.vibrate(200)
                }
            }
        } catch (e: Exception) {
            android.util.Log.e("Reclaim", "Vibration failed: ${e.message}")
        }
    }

    private fun showInterruptionScreen() {
        if (!Settings.canDrawOverlays(this)) {
            android.util.Log.w("Reclaim", "No overlay permission")
            return
        }

        val intent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra("route", "/interruption")
        }
        startActivity(intent)
    }

    private fun showCheckInScreen() {
        if (!Settings.canDrawOverlays(this)) {
            android.util.Log.w("Reclaim", "No overlay permission")
            return
        }

        val intent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra("route", "/check_in")
        }
        startActivity(intent)
    }

    fun snooze(durationMinutes: Int) {
        isSnoozed = true
        snoozeUntil = System.currentTimeMillis() + (durationMinutes * 60 * 1000L)
        // Reset foreground tracking so threshold restarts after snooze
        currentForegroundApp = null
        currentAppForegroundSince = 0
        android.util.Log.d("Reclaim", "Snoozed for ${durationMinutes}m")
    }

    fun pauseIntentional(durationMinutes: Int) {
        isPausedIntentional = true
        intentionalPauseUntil = System.currentTimeMillis() + (durationMinutes * 60 * 1000L)
        currentForegroundApp = null
        currentAppForegroundSince = 0
        android.util.Log.d("Reclaim", "Intentional pause for ${durationMinutes}m")
    }

    fun startTaskTimer(durationMinutes: Int) {
        isTaskTimerRunning = true
        taskTimerEndTime = System.currentTimeMillis() + (durationMinutes * 60 * 1000L)
        currentForegroundApp = null
        currentAppForegroundSince = 0
        android.util.Log.d("Reclaim", "Task timer started for ${durationMinutes}m")
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Reclaim Monitor",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Monitoring for mindless phone usage"
                setShowBadge(false)
            }
            val nm = getSystemService(NotificationManager::class.java)
            nm.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification {
        val pendingIntent = PendingIntent.getActivity(
            this, 0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Reclaim")
            .setContentText("Watching for drift")
            .setSmallIcon(android.R.drawable.ic_menu_view)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .setSilent(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }
}