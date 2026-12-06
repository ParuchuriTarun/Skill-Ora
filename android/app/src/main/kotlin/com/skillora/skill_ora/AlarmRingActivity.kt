package com.skillora.skill_ora

import android.app.Activity
import android.app.NotificationManager
import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.media.AudioAttributes
import android.media.Ringtone
import android.media.RingtoneManager
import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.view.Gravity
import android.view.WindowManager
import android.widget.Button
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class AlarmRingActivity : Activity() {
    private var ringtone: Ringtone? = null
    private var vibrator: Vibrator? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
            )
        }

        window.statusBarColor = Color.parseColor("#FFFFFF")
        window.navigationBarColor = Color.parseColor("#FFFFFF")

        val alarmId = intent.getStringExtra("alarm_id") ?: "alarm"
        val label = intent.getStringExtra("alarm_label") ?: "Study & Focus Alarm"

        startAlarmSoundAndVibration()

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#FFFFFF"))
            setPadding(72, 96, 72, 96)
        }

        val logoView = ImageView(this).apply {
            setImageResource(R.mipmap.ic_launcher)
        }

        val timeStr = SimpleDateFormat("hh:mm a", Locale.getDefault()).format(Date())

        val badge = TextView(this).apply {
            text = "SKILL ORA ALARM"
            setTextColor(Color.parseColor("#FFFFFF"))
            textSize = 11.5f
            typeface = Typeface.DEFAULT_BOLD
            letterSpacing = 0.14f
            gravity = Gravity.CENTER
            setPadding(36, 14, 36, 14)
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#258BE6"))
                cornerRadius = 100f
            }
        }

        val timeView = TextView(this).apply {
            text = timeStr
            setTextColor(Color.parseColor("#132642"))
            textSize = 48f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, 36, 0, 12)
        }

        val labelView = TextView(this).apply {
            text = label
            setTextColor(Color.parseColor("#4D6485"))
            textSize = 19f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, 56)
        }

        val dismissBtn = Button(this).apply {
            text = "Dismiss Alarm"
            setTextColor(Color.parseColor("#FFFFFF"))
            textSize = 17f
            typeface = Typeface.DEFAULT_BOLD
            isAllCaps = false
            setPadding(48, 34, 48, 34)
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#258BE6"))
                cornerRadius = 32f
            }
            setOnClickListener {
                stopAlarmSoundAndVibration(alarmId)
                finish()
            }
        }

        val snoozeBtn = Button(this).apply {
            text = "Snooze 5 Minutes"
            setTextColor(Color.parseColor("#132642"))
            textSize = 15f
            isAllCaps = false
            setPadding(48, 28, 48, 28)
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#F2F7FD"))
                cornerRadius = 32f
                setStroke(2, Color.parseColor("#D8E6F7"))
            }
            setOnClickListener {
                stopAlarmSoundAndVibration(alarmId)
                AlarmScheduler.scheduleSnooze(this@AlarmRingActivity, alarmId, label, 5)
                finish()
            }
        }

        root.addView(
            logoView,
            LinearLayout.LayoutParams(176, 176).apply { bottomMargin = 28 }
        )
        root.addView(badge)
        root.addView(timeView)
        root.addView(labelView)
        root.addView(
            dismissBtn,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = 24 }
        )
        root.addView(
            snoozeBtn,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )
        setContentView(root)
    }

    private fun startAlarmSoundAndVibration() {
        try {
            val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            ringtone = RingtoneManager.getRingtone(this, uri)?.apply {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    isLooping = true
                }
                audioAttributes = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                play()
            }
        } catch (_: Exception) {
        }

        try {
            vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                vm.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }
            val pattern = longArrayOf(0, 600, 400, 600, 400)
            vibrator?.vibrate(VibrationEffect.createWaveform(pattern, 0))
        } catch (_: Exception) {
        }
    }

    private fun stopAlarmSoundAndVibration(alarmId: String) {
        try {
            ringtone?.stop()
        } catch (_: Exception) {
        }
        try {
            vibrator?.cancel()
        } catch (_: Exception) {
        }
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.cancel(alarmId.hashCode())
    }

    override fun onDestroy() {
        try {
            ringtone?.stop()
        } catch (_: Exception) {
        }
        try {
            vibrator?.cancel()
        } catch (_: Exception) {
        }
        super.onDestroy()
    }
}
