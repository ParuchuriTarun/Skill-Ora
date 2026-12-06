package com.skillora.skill_ora

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

object AlarmScheduler {
    private const val PREFS_NAME = "skill_ora_alarms_prefs"
    private const val KEY_ALARMS_JSON = "alarms_json"

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun canScheduleExactAlarms(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        return am.canScheduleExactAlarms()
    }

    fun scheduleAlarm(
        context: Context,
        id: String,
        hour: Int,
        minute: Int,
        label: String,
        daysOfWeek: List<Int>,
        enabled: Boolean
    ): Long {
        saveAlarmDefinition(context, id, hour, minute, label, daysOfWeek, enabled)
        cancelPendingAlarm(context, id)

        if (!enabled) return 0L

        val triggerAt = computeNextTriggerMillis(hour, minute, daysOfWeek)
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pendingIntent = buildPendingIntent(context, id, label, hour, minute, daysOfWeek)

        val showIntent = PendingIntent.getActivity(
            context,
            id.hashCode() + 1,
            Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        if (canScheduleExactAlarms(context)) {
            val info = AlarmManager.AlarmClockInfo(triggerAt, showIntent)
            am.setAlarmClock(info, pendingIntent)
        } else {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pendingIntent)
        }
        return triggerAt
    }

    fun scheduleSnooze(context: Context, id: String, label: String, minutes: Int = 5) {
        val triggerAt = System.currentTimeMillis() + minutes * 60_000L
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, AlarmReceiver::class.java).apply {
            putExtra("alarm_id", "${id}_snooze")
            putExtra("alarm_label", "$label (Snoozed)")
            putExtra("is_snooze", true)
        }
        val pi = PendingIntent.getBroadcast(
            context,
            "${id}_snooze".hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        if (canScheduleExactAlarms(context)) {
            am.setAlarmClock(AlarmManager.AlarmClockInfo(triggerAt, pi), pi)
        } else {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
        }
    }

    fun cancelAlarm(context: Context, id: String) {
        cancelPendingAlarm(context, id)
        removeAlarmDefinition(context, id)
    }

    private fun cancelPendingAlarm(context: Context, id: String) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, AlarmReceiver::class.java)
        val pi = PendingIntent.getBroadcast(
            context,
            id.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        am.cancel(pi)
    }

    private fun buildPendingIntent(
        context: Context,
        id: String,
        label: String,
        hour: Int,
        minute: Int,
        daysOfWeek: List<Int>
    ): PendingIntent {
        val intent = Intent(context, AlarmReceiver::class.java).apply {
            putExtra("alarm_id", id)
            putExtra("alarm_label", label)
            putExtra("alarm_hour", hour)
            putExtra("alarm_minute", minute)
            putIntegerArrayListExtra("alarm_days", ArrayList(daysOfWeek))
        }
        return PendingIntent.getBroadcast(
            context,
            id.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    fun computeNextTriggerMillis(hour: Int, minute: Int, daysOfWeek: List<Int>): Long {
        val now = Calendar.getInstance()
        val candidate = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }

        if (daysOfWeek.isEmpty()) {
            if (!candidate.after(now)) {
                candidate.add(Calendar.DAY_OF_YEAR, 1)
            }
            return candidate.timeInMillis
        }

        for (offset in 0..7) {
            val check = (candidate.clone() as Calendar).apply {
                add(Calendar.DAY_OF_YEAR, offset)
            }
            if (!check.after(now)) continue
            val calDow = check.get(Calendar.DAY_OF_WEEK)
            val dartDow = if (calDow == Calendar.SUNDAY) 7 else calDow - 1
            if (daysOfWeek.contains(dartDow)) {
                return check.timeInMillis
            }
        }
        candidate.add(Calendar.DAY_OF_YEAR, 1)
        return candidate.timeInMillis
    }

    private fun saveAlarmDefinition(
        context: Context,
        id: String,
        hour: Int,
        minute: Int,
        label: String,
        daysOfWeek: List<Int>,
        enabled: Boolean
    ) {
        val arr = JSONArray(prefs(context).getString(KEY_ALARMS_JSON, "[]") ?: "[]")
        val nextArr = JSONArray()
        for (i in 0 until arr.length()) {
            val obj = arr.getJSONObject(i)
            if (obj.optString("id") != id) {
                nextArr.put(obj)
            }
        }
        val newObj = JSONObject().apply {
            put("id", id)
            put("hour", hour)
            put("minute", minute)
            put("label", label)
            put("enabled", enabled)
            put("daysOfWeek", JSONArray(daysOfWeek))
        }
        nextArr.put(newObj)
        prefs(context).edit().putString(KEY_ALARMS_JSON, nextArr.toString()).apply()
    }

    private fun removeAlarmDefinition(context: Context, id: String) {
        val arr = JSONArray(prefs(context).getString(KEY_ALARMS_JSON, "[]") ?: "[]")
        val nextArr = JSONArray()
        for (i in 0 until arr.length()) {
            val obj = arr.getJSONObject(i)
            if (obj.optString("id") != id) {
                nextArr.put(obj)
            }
        }
        prefs(context).edit().putString(KEY_ALARMS_JSON, nextArr.toString()).apply()
    }

    fun rescheduleAllFromPrefs(context: Context) {
        val arr = JSONArray(prefs(context).getString(KEY_ALARMS_JSON, "[]") ?: "[]")
        for (i in 0 until arr.length()) {
            val obj = arr.getJSONObject(i)
            if (!obj.optBoolean("enabled", false)) continue
            val id = obj.optString("id")
            val hour = obj.optInt("hour", 7)
            val minute = obj.optInt("minute", 0)
            val label = obj.optString("label", "Skill Ora Alarm")
            val daysJson = obj.optJSONArray("daysOfWeek") ?: JSONArray()
            val days = ArrayList<Int>()
            for (j in 0 until daysJson.length()) {
                days.add(daysJson.getInt(j))
            }
            scheduleAlarm(context, id, hour, minute, label, days, true)
        }
    }
}
