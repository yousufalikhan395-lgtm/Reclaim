package com.reclaim.app

import android.app.AppOpsManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.content.pm.PackageManager
import android.content.pm.ApplicationInfo
import androidx.annotation.NonNull
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.reclaim.app/monitor"
    private var methodChannel: MethodChannel? = null
    private var pendingRoute: String? = null

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)

        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialRoute" -> {
                    val route = pendingRoute
                    pendingRoute = null
                    result.success(route)
                }

                "hasUsageStatsPermission" -> {
                    result.success(hasUsageStatsPermission())
                }

                "requestUsageStatsPermission" -> {
                    val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
                    startActivity(intent)
                    result.success(null)
                }

                "hasOverlayPermission" -> {
                    result.success(Settings.canDrawOverlays(this))
                }

                "requestOverlayPermission" -> {
                    val intent = Intent(
                        Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                        Uri.parse("package:$packageName")
                    )
                    startActivity(intent)
                    result.success(null)
                }

                "hasNotificationPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        result.success(
                            ContextCompat.checkSelfPermission(
                                this,
                                android.Manifest.permission.POST_NOTIFICATIONS
                            ) == PackageManager.PERMISSION_GRANTED
                        )
                    } else {
                        result.success(true)
                    }
                }

                "requestNotificationPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(android.Manifest.permission.POST_NOTIFICATIONS),
                            1001
                        )
                    }
                    result.success(null)
                }

                "isBatteryOptimizationExempt" -> {
                    val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                    result.success(pm.isIgnoringBatteryOptimizations(packageName))
                }

                "requestBatteryOptimizationExemption" -> {
                    val intent = Intent(
                        Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                        Uri.parse("package:$packageName")
                    )
                    startActivity(intent)
                    result.success(null)
                }

                "startMonitorService" -> {
                    val appPackages = call.argument<List<String>>("appPackages") ?: listOf()
                    val appConfigs = call.argument<List<Map<String, Any>>>("appConfigs") ?: listOf()
                    val snoozeDuration = call.argument<Int>("snoozeDurationMinutes") ?: 10
                    val taskTimer = call.argument<Int>("taskTimerDurationMinutes") ?: 15
                    val intentionalPause = call.argument<Int>("intentionalPauseDurationMinutes") ?: 45
                    val globalVibration = call.argument<Boolean>("globalVibrationEnabled") ?: true

                    // Safely convert appConfigs to JSON string
                    val configsJsonArray = JSONArray()
                    for (config in appConfigs) {
                        val obj = JSONObject()
                        obj.put("packageName", config["packageName"]?.toString() ?: "")
                        // Handle both Int and Long from Flutter
                        obj.put("usageThresholdMinutes", toInt(config["usageThresholdMinutes"], 8))
                        obj.put("gracePeriodSeconds", toInt(config["gracePeriodSeconds"], 30))
                        obj.put("vibrationEnabled", config["vibrationEnabled"] as? Boolean ?: true)
                        configsJsonArray.put(obj)
                    }

                    android.util.Log.d("Reclaim", "Starting service with ${appPackages.size} apps, configs: $configsJsonArray")

                    val serviceIntent = Intent(this, UsageMonitorService::class.java).apply {
                        putStringArrayListExtra("appPackages", ArrayList(appPackages))
                        putExtra("appConfigsJson", configsJsonArray.toString())
                        putExtra("snoozeDurationMinutes", snoozeDuration)
                        putExtra("taskTimerDurationMinutes", taskTimer)
                        putExtra("intentionalPauseDurationMinutes", intentionalPause)
                        putExtra("globalVibrationEnabled", globalVibration)
                    }

                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(serviceIntent)
                    } else {
                        startService(serviceIntent)
                    }

                    val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                    prefs.edit().putBoolean("flutter.service_running", true).apply()

                    result.success(null)
                }

                "stopMonitorService" -> {
                    val serviceIntent = Intent(this, UsageMonitorService::class.java)
                    stopService(serviceIntent)

                    val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                    prefs.edit().putBoolean("flutter.service_running", false).apply()

                    result.success(null)
                }

                "isServiceRunning" -> {
                    result.success(UsageMonitorService.isRunning)
                }

                "getInstalledApps" -> {
                    val apps = getInstalledUserApps()
                    result.success(apps)
                }

                "startTaskTimer" -> {
                    val duration = call.argument<Int>("durationMinutes") ?: 15
                    UsageMonitorService.instance?.startTaskTimer(duration)
                    result.success(null)
                }

                "snooze" -> {
                    val duration = call.argument<Int>("durationMinutes") ?: 10
                    UsageMonitorService.instance?.snooze(duration)
                    result.success(null)
                }

                "pauseForApp" -> {
                    val duration = call.argument<Int>("durationMinutes") ?: 45
                    UsageMonitorService.instance?.pauseIntentional(duration)
                    result.success(null)
                }

                "resetAllTimers" -> {
                    UsageMonitorService.instance?.resetAllTimers()
                    result.success(null)
                }

                "getTimerStates" -> {
                    val states = UsageMonitorService.instance?.getTimerStates() ?: mapOf(
                        "isSnoozed" to false,
                        "snoozeRemainingMs" to 0L,
                        "isTaskTimerRunning" to false,
                        "taskTimerRemainingMs" to 0L,
                        "isPausedIntentional" to false,
                        "intentionalPauseRemainingMs" to 0L
                    )
                    result.success(states)
                }

                "triggerTestInterruption" -> {
                    UsageMonitorService.instance?.triggerTestInterruption()
                    result.success(null)
                }

                "closeOverlay" -> {
                    result.success(null)
                }

                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    /**
     * Safely convert a value from Flutter (could be Int, Long, or null) to Int
     */
    private fun toInt(value: Any?, default: Int): Int {
        return when (value) {
            is Int -> value
            is Long -> value.toInt()
            is Double -> value.toInt()
            is String -> value.toIntOrNull() ?: default
            else -> default
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent?) {
        val route = intent?.getStringExtra("route")
        if (route != null && route.isNotEmpty()) {
            val channel = methodChannel
            if (channel != null) {
                try {
                    channel.invokeMethod("navigateToRoute", route)
                } catch (e: Exception) {
                    pendingRoute = route
                }
            } else {
                pendingRoute = route
            }
        }
    }

    private fun hasUsageStatsPermission(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                android.os.Process.myUid(),
                packageName
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                android.os.Process.myUid(),
                packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun getInstalledUserApps(): List<Map<String, String>> {
        val pm = packageManager
        val apps = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.getInstalledApplications(PackageManager.ApplicationInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            pm.getInstalledApplications(PackageManager.GET_META_DATA)
        }

        return apps
            .filter { (it.flags and ApplicationInfo.FLAG_SYSTEM) == 0 }
            .filter { it.packageName != packageName }
            .map {
                mapOf(
                    "name" to (pm.getApplicationLabel(it)?.toString() ?: it.packageName),
                    "package" to it.packageName
                )
            }
            .sortedBy { it["name"]?.lowercase() ?: "" }
    }
}