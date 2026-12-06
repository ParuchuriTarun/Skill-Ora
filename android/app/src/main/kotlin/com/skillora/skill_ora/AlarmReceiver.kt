package com.skillora.skill_ora

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat

class AlarmReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getStringExtra("alarm_id") ?: "alarm"
        val label = intent.getStringExtra("alarm_label") ?: "Skill Ora Alarm"
        val hour = intent.getIntExtra("alarm_hour", 7)
        val minute = intent.getIntExtra("alarm_minute", 0)
        val days = intent.getIntegerArrayListExtra("alarm_days") ?: arrayListOf()
        val isSnooze = intent.getBooleanExtra("is_snooze", false)

        if (!isSnooze && days.isNotEmpty()) {
            AlarmScheduler.scheduleAlarm(context, id, hour, minute, label, days, true)
        }

        val ringIntent = Intent(context, AlarmRingActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            )
            putExtra("alarm_id", id)
            putExtra("alarm_label", label)
        }

        val fullScreenPi = PendingIntent.getActivity(
            context,
            id.hashCode() + 2,
            ringIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val channelId = "skill_ora_alarms_channel"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                channelId,
                "Skill Ora Alarms",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Study & schedule alarms"
                enableVibration(true)
            }
            nm.createNotificationChannel(channel)
        }

        val notification = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle("Skill Ora Alarm")
            .setContentText(label)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setAutoCancel(true)
            .setFullScreenIntent(fullScreenPi, true)
            .setContentIntent(fullScreenPi)
            .build()

        nm.notify(id.hashCode(), notification)
        try {
            context.startActivity(ringIntent)
        } catch (_: Exception) {
        }
    }
}
