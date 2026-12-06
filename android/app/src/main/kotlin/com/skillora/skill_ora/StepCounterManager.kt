package com.skillora.skill_ora

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import androidx.core.content.ContextCompat
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

class StepCounterManager(private val context: Context) : SensorEventListener {
    private val prefs = context.getSharedPreferences("skill_ora_steps_prefs", Context.MODE_PRIVATE)
    private val sensorManager = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private val stepCounterSensor: Sensor? = sensorManager.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
    private val stepDetectorSensor: Sensor? = sensorManager.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR)
    private var isListening = false
    private var listener: ((Map<String, Any>) -> Unit)? = null

    fun setUpdateListener(callback: ((Map<String, Any>) -> Unit)?) {
        listener = callback
    }

    fun hasActivityRecognitionPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return true
        return ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.ACTIVITY_RECOGNITION
        ) == PackageManager.PERMISSION_GRANTED
    }

    fun hasHardwareStepSensor(): Boolean = stepCounterSensor != null || stepDetectorSensor != null

    fun startListening() {
        if (isListening || !hasActivityRecognitionPermission()) return
        if (stepCounterSensor != null) {
            sensorManager.registerListener(this, stepCounterSensor, SensorManager.SENSOR_DELAY_UI)
            isListening = true
        } else if (stepDetectorSensor != null) {
            sensorManager.registerListener(this, stepDetectorSensor, SensorManager.SENSOR_DELAY_UI)
            isListening = true
        }
    }

    fun stopListening() {
        if (!isListening) return
        sensorManager.unregisterListener(this)
        isListening = false
    }

    private fun todayKey(): String = SimpleDateFormat("yyyy-MM-dd", Locale.getDefault()).format(Date())

    override fun onSensorChanged(event: SensorEvent?) {
        if (event == null) return
        val today = todayKey()
        if (event.sensor.type == Sensor.TYPE_STEP_COUNTER) {
            val totalSinceBoot = event.values[0].toInt()
            val savedDate = prefs.getString("current_date", "")
            var baseline = prefs.getInt("baseline_steps", -1)

            if (savedDate != today || baseline < 0 || totalSinceBoot < baseline) {
                baseline = totalSinceBoot
                val prevTodaySteps = if (savedDate == today) prefs.getInt("steps_$today", 0) else 0
                prefs.edit()
                    .putString("current_date", today)
                    .putInt("baseline_steps", baseline)
                    .putInt("carried_steps_$today", prevTodaySteps)
                    .apply()
            }

            val carried = prefs.getInt("carried_steps_$today", 0)
            val sensorDelta = (totalSinceBoot - baseline).coerceAtLeast(0)
            val totalToday = carried + sensorDelta
            prefs.edit()
                .putString("current_date", today)
                .putInt("steps_$today", totalToday)
                .apply()
            listener?.invoke(buildTodayStepSummaryMap())
        } else if (event.sensor.type == Sensor.TYPE_STEP_DETECTOR) {
            val current = prefs.getInt("steps_$today", 0) + 1
            prefs.edit()
                .putString("current_date", today)
                .putInt("steps_$today", current)
                .apply()
            listener?.invoke(buildTodayStepSummaryMap())
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    private fun buildTodayStepSummaryMap(): Map<String, Any> {
        val today = todayKey()
        val todaySteps = prefs.getInt("steps_$today", 0)
        val history = ArrayList<Map<String, Any>>()
        val dateFmt = SimpleDateFormat("yyyy-MM-dd", Locale.getDefault())
        val dayFmt = SimpleDateFormat("EEE", Locale.getDefault())

        for (offset in 6 downTo 0) {
            val cal = Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, -offset) }
            val key = dateFmt.format(cal.time)
            history.add(
                mapOf(
                    "date" to key,
                    "dayLabel" to dayFmt.format(cal.time),
                    "steps" to prefs.getInt("steps_$key", 0)
                )
            )
        }

        return mapOf(
            "todaySteps" to todaySteps,
            "hasSensor" to hasHardwareStepSensor(),
            "hasPermission" to hasActivityRecognitionPermission(),
            "history" to history
        )
    }

    fun getTodayStepSummary(): Map<String, Any> {
        startListening()
        return buildTodayStepSummaryMap()
    }
}
