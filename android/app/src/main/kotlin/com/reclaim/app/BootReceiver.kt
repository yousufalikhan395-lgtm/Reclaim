package com.reclaim.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == "android.intent.action.QUICKBOOT_POWERON"
        ) {
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val wasRunning = prefs.getBoolean("flutter.service_running", false)

            if (wasRunning) {
                // Fix: Retrieve list as JSON string and parse it
                val appsJson = prefs.getString("flutter.selected_apps", null) ?: return
                val apps = parseStringList(appsJson)
                
                val snooze = prefs.getInt("flutter.snooze_duration", 10)
                val taskTimer = prefs.getInt("flutter.task_timer_duration", 15)
                val intentionalPause = prefs.getInt("flutter.intentional_pause_duration", 45)

                val serviceIntent = Intent(context, UsageMonitorService::class.java).apply {
                    putStringArrayListExtra("appPackages", ArrayList(apps))
                    putExtra("usageThresholdMinutes", 8)
                    putExtra("snoozeDurationMinutes", snooze)
                    putExtra("taskTimerDurationMinutes", taskTimer)
                    putExtra("intentionalPauseDurationMinutes", intentionalPause)
                }

                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(serviceIntent)
                } else {
                    context.startService(serviceIntent)
                }
            }
        }
    }
    
    // Helper function to parse JSON array string
    private fun parseStringList(jsonString: String): List<String> {
        return try {
            val jsonArray = JSONArray(jsonString)
            List(jsonArray.length()) { index -> jsonArray.getString(index) }
        } catch (e: Exception) {
            emptyList()
        }
    }
}