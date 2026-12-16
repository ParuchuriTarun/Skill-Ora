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
import kotlin.math.abs
import kotlin.math.sqrt

class StepCounterManager(private val context: Context) : SensorEventListener {
    private val prefs = context.getSharedPreferences("skill_ora_steps_prefs", Context.MODE_PRIVATE)
    private val sensorManager = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private val stepCounterSensor: Sensor? = sensorManager.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
    private val stepDetectorSensor: Sensor? = sensorManager.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR)
    private val accelSensor: Sensor? = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)

    private var counterRegistered = false
    private var detectorRegistered = false
    private var accelRegistered = false
    private var hardwareCounterActive = false
    private var hardwareDetectorActive = false
    private var listener: ((Map<String, Any>) -> Unit)? = null

    // Accelerometer fallback pedometer state
    private var gravityFiltered = SensorManager.GRAVITY_EARTH
    private var abovePeak = false
    private var lastStepMs = 0L
    private var pendingRhythmSteps = 0

    fun setUpdateListener(callback: ((Map<String, Any>) -> Unit)?) {
        listener = callback
    }

    fun isTrackingEnabled(): Boolean = prefs.getBoolean("tracking_enabled", true)

    fun setTrackingEnabled(enabled: Boolean): Map<String, Any> {
        prefs.edit().putBoolean("tracking_enabled", enabled).apply()
        if (enabled) {
            startListening(foreground = true)
        } else {
            stopListening()
        }
        val summary = buildTodayStepSummaryMap()
        listener?.invoke(summary)
        return summary
    }

    fun hasActivityRecognitionPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return true
        return ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.ACTIVITY_RECOGNITION
        ) == PackageManager.PERMISSION_GRANTED
    }

    fun hasHardwareStepSensor(): Boolean =
        stepCounterSensor != null || stepDetectorSensor != null || accelSensor != null

    fun startListening(foreground: Boolean = true) {
        if (!isTrackingEnabled()) return
        if (!hasActivityRecognitionPermission() && accelSensor == null) return

        val canUseHw = hasActivityRecognitionPermission()
        if (canUseHw && stepCounterSensor != null && !counterRegistered) {
            counterRegistered = sensorManager.registerListener(
                this,
                stepCounterSensor,
                SensorManager.SENSOR_DELAY_FASTEST,
                0
            )
            if (counterRegistered) {
                try {
                    sensorManager.flush(this)
                } catch (_: Exception) {
                }
            }
        }
        if (canUseHw && stepDetectorSensor != null && !detectorRegistered) {
            detectorRegistered = sensorManager.registerListener(
                this,
                stepDetectorSensor,
                SensorManager.SENSOR_DELAY_FASTEST,
                0
            )
        }
        // Always arm accelerometer fallback while foregrounded until hardware proves active
        if (foreground && accelSensor != null && !accelRegistered &&
            !hardwareCounterActive && !hardwareDetectorActive
        ) {
            accelRegistered = sensorManager.registerListener(
                this,
                accelSensor,
                SensorManager.SENSOR_DELAY_GAME,
                0
            )
        }
    }

    fun onAppPaused() {
        // Unregister accelerometer on background to preserve battery; keep hardware step counter
        // alive whenever trackingEnabled == true so steps walked in pocket still count.
        if (accelRegistered) {
            sensorManager.unregisterListener(this, accelSensor)
            accelRegistered = false
        }
        if (!isTrackingEnabled()) {
            stopListening()
        }
    }

    fun stopListening() {
        if (counterRegistered || detectorRegistered || accelRegistered) {
            sensorManager.unregisterListener(this)
        }
        counterRegistered = false
        detectorRegistered = false
        accelRegistered = false
        pendingRhythmSteps = 0
        abovePeak = false
    }

    private fun todayKey(): String = SimpleDateFormat("yyyy-MM-dd", Locale.getDefault()).format(Date())

    override fun onSensorChanged(event: SensorEvent?) {
        if (event == null || !isTrackingEnabled()) return
        val today = todayKey()

        when (event.sensor.type) {
            Sensor.TYPE_STEP_COUNTER -> {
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
                if (sensorDelta > 0) {
                    hardwareCounterActive = true
                    if (accelRegistered) {
                        sensorManager.unregisterListener(this, accelSensor)
                        accelRegistered = false
                    }
                }
                val totalToday = maxOf(prefs.getInt("steps_$today", 0), carried + sensorDelta)
                prefs.edit()
                    .putString("current_date", today)
                    .putInt("steps_$today", totalToday)
                    .apply()
                listener?.invoke(buildTodayStepSummaryMap())
            }

            Sensor.TYPE_STEP_DETECTOR -> {
                hardwareDetectorActive = true
                if (accelRegistered) {
                    sensorManager.unregisterListener(this, accelSensor)
                    accelRegistered = false
                }
                if (!hardwareCounterActive) {
                    val current = prefs.getInt("steps_$today", 0) + 1
                    prefs.edit()
                        .putString("current_date", today)
                        .putInt("steps_$today", current)
                        .apply()
                    listener?.invoke(buildTodayStepSummaryMap())
                }
            }

            Sensor.TYPE_ACCELEROMETER -> {
                if (hardwareCounterActive || hardwareDetectorActive) return
                val x = event.values[0]
                val y = event.values[1]
                val z = event.values[2]
                val mag = sqrt(x * x + y * y + z * z)
                gravityFiltered = 0.85f * gravityFiltered + 0.15f * mag
                val linear = abs(mag - gravityFiltered)
                val nowMs = System.currentTimeMillis()

                if (!abovePeak && linear > 1.85f) {
                    abovePeak = true
                    val dt = nowMs - lastStepMs
                    if (dt in 270..2200) {
                        lastStepMs = nowMs
                        pendingRhythmSteps++
                        if (pendingRhythmSteps == 2) {
                            // Commit the 2 confirmed opening rhythmic steps together
                            val current = prefs.getInt("steps_$today", 0) + 2
                            prefs.edit()
                                .putString("current_date", today)
                                .putInt("steps_$today", current)
                                .apply()
                            listener?.invoke(buildTodayStepSummaryMap())
                        } else if (pendingRhythmSteps > 2) {
                            val current = prefs.getInt("steps_$today", 0) + 1
                            prefs.edit()
                                .putString("current_date", today)
                                .putInt("steps_$today", current)
                                .apply()
                            listener?.invoke(buildTodayStepSummaryMap())
                        }
                    } else if (dt > 2200 || lastStepMs == 0L) {
                        lastStepMs = nowMs
                        pendingRhythmSteps = 1
                    }
                } else if (abovePeak && linear < 0.85f) {
                    abovePeak = false
                }
            }
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    private fun buildTodayStepSummaryMap(): Map<String, Any> {
        val today = todayKey()
        val todaySteps = prefs.getInt("steps_$today", 0)
        val dateFmt = SimpleDateFormat("yyyy-MM-dd", Locale.getDefault())
        val dayFmt = SimpleDateFormat("EEE", Locale.getDefault())

        val history7 = ArrayList<Map<String, Any>>()
        for (offset in 6 downTo 0) {
            val cal = Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, -offset) }
            val key = dateFmt.format(cal.time)
            history7.add(
                mapOf(
                    "date" to key,
                    "dayLabel" to dayFmt.format(cal.time),
                    "steps" to prefs.getInt("steps_$key", 0)
                )
            )
        }

        val history30 = ArrayList<Map<String, Any>>()
        for (offset in 29 downTo 0) {
            val cal = Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, -offset) }
            val key = dateFmt.format(cal.time)
            history30.add(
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
            "isTracking" to isTrackingEnabled(),
            "history" to history7,
            "history30" to history30
        )
    }

    fun getTodayStepSummary(): Map<String, Any> {
        startListening(foreground = true)
        if (counterRegistered) {
            try {
                sensorManager.flush(this)
            } catch (_: Exception) {
            }
        }
        return buildTodayStepSummaryMap()
    }
}
