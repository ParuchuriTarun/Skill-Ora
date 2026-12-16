package com.skillora.skill_ora

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val channelName = "com.skillora.skill_ora/native"
    private val updaterProgressChannel = "com.skillora.skill_ora/updater_progress"
    private val stepsChannel = "com.skillora.skill_ora/steps"
    private val requestCodePermissions = 1001
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var updateProgressSink: EventChannel.EventSink? = null
    private var stepEventsSink: EventChannel.EventSink? = null
    private lateinit var stepCounterManager: StepCounterManager
    private lateinit var soundEffectsManager: SoundEffectsManager
    private val bgExecutor = Executors.newCachedThreadPool()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        stepCounterManager = StepCounterManager(this)
        soundEffectsManager = SoundEffectsManager(this)
    }

    override fun onResume() {
        super.onResume()
        if (::stepCounterManager.isInitialized) {
            stepCounterManager.startListening(foreground = true)
            stepEventsSink?.success(stepCounterManager.getTodayStepSummary())
        }
    }

    override fun onPause() {
        if (::stepCounterManager.isInitialized) {
            stepCounterManager.onAppPaused()
        }
        super.onPause()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        if (!::stepCounterManager.isInitialized) {
            stepCounterManager = StepCounterManager(this)
        }
        if (!::soundEffectsManager.isInitialized) {
            soundEffectsManager = SoundEffectsManager(this)
        }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, updaterProgressChannel)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    updateProgressSink = events
                }

                override fun onCancel(arguments: Any?) {
                    updateProgressSink = null
                }
            })

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, stepsChannel)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    stepEventsSink = events
                    stepCounterManager.setUpdateListener { summary ->
                        runOnUiThread { stepEventsSink?.success(summary) }
                    }
                    stepEventsSink?.success(stepCounterManager.getTodayStepSummary())
                }

                override fun onCancel(arguments: Any?) {
                    stepEventsSink = null
                    stepCounterManager.setUpdateListener(null)
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "checkPermissions" -> {
                        result.success(
                            mapOf(
                                "usageStats" to AppUsageAndBlockerManager.hasUsageStatsPermission(this),
                                "accessibility" to AppUsageAndBlockerManager.isAccessibilityServiceEnabled(this),
                                "contacts" to ContactsReader.hasContactsPermission(this),
                                "activityRecognition" to stepCounterManager.hasActivityRecognitionPermission(),
                                "exactAlarm" to AlarmScheduler.canScheduleExactAlarms(this),
                                "notifications" to hasNotificationPermission()
                            )
                        )
                    }

                    "requestRuntimePermissions" -> {
                        requestMissingRuntimePermissions(result)
                    }

                    "openUsageStatsSettings" -> {
                        AppUsageAndBlockerManager.openUsageStatsSettings(this)
                        result.success(true)
                    }

                    "openAccessibilitySettings" -> {
                        AppUsageAndBlockerManager.openAccessibilitySettings(this)
                        result.success(true)
                    }

                    "openExactAlarmSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            try {
                                val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                                    data = Uri.parse("package:$packageName")
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(intent)
                            } catch (_: Exception) {
                                AppUsageAndBlockerManager.openAppDetailsSettings(this)
                            }
                        }
                        result.success(true)
                    }

                    "openAppDetailsSettings" -> {
                        AppUsageAndBlockerManager.openAppDetailsSettings(this)
                        result.success(true)
                    }

                    "getInstalledApps" -> {
                        bgExecutor.execute {
                            val apps = AppUsageAndBlockerManager.getInstalledLaunchableApps(this)
                            runOnUiThread { result.success(apps) }
                        }
                    }

                    "getScreenTimeStats" -> {
                        bgExecutor.execute {
                            val report = AppUsageAndBlockerManager.getScreenTimeReport(this)
                            runOnUiThread { result.success(report) }
                        }
                    }

                    "syncBlockerConfig" -> {
                        @Suppress("UNCHECKED_CAST")
                        val args = call.arguments as? Map<String, Any?> ?: emptyMap()
                        bgExecutor.execute {
                            AppUsageAndBlockerManager.syncBlockerConfig(this, args)
                            runOnUiThread { result.success(true) }
                        }
                    }

                    "scheduleAlarm" -> {
                        val id = call.argument<String>("id") ?: "alarm"
                        val hour = call.argument<Int>("hour") ?: 7
                        val minute = call.argument<Int>("minute") ?: 0
                        val label = call.argument<String>("label") ?: "Skill Ora Alarm"
                        val days = call.argument<List<Int>>("daysOfWeek") ?: emptyList()
                        val enabled = call.argument<Boolean>("enabled") ?: true
                        val triggerAt = AlarmScheduler.scheduleAlarm(
                            this, id, hour, minute, label, days, enabled
                        )
                        result.success(triggerAt)
                    }

                    "cancelAlarm" -> {
                        val id = call.argument<String>("id") ?: ""
                        AlarmScheduler.cancelAlarm(this, id)
                        result.success(true)
                    }

                    "getTodaySteps" -> {
                        result.success(stepCounterManager.getTodayStepSummary())
                    }

                    "setStepTrackingEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: true
                        result.success(stepCounterManager.setTrackingEnabled(enabled))
                    }

                    "getContacts" -> {
                        bgExecutor.execute {
                            val data = ContactsReader.readContacts(this)
                            runOnUiThread { result.success(data) }
                        }
                    }

                    "getPdfPageCount" -> {
                        val path = call.argument<String>("path") ?: ""
                        bgExecutor.execute {
                            try {
                                val count = PdfRendererHelper.getPageCount(path)
                                runOnUiThread { result.success(count) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("PDF_ERROR", e.message, null) }
                            }
                        }
                    }

                    "renderPdfPage" -> {
                        val path = call.argument<String>("path") ?: ""
                        val pageIndex = call.argument<Int>("pageIndex") ?: 0
                        val width = call.argument<Int>("width") ?: 1080
                        bgExecutor.execute {
                            try {
                                val bytes = PdfRendererHelper.renderPage(path, pageIndex, width)
                                runOnUiThread { result.success(bytes) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("PDF_ERROR", e.message, null) }
                            }
                        }
                    }

                    "createPdfFromImages" -> {
                        val imagePaths = call.argument<List<String>>("imagePaths") ?: emptyList()
                        val outputPath = call.argument<String>("outputPath") ?: ""
                        bgExecutor.execute {
                            try {
                                val pages = PdfRendererHelper.createPdfFromImages(imagePaths, outputPath)
                                runOnUiThread { result.success(pages) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("PDF_CREATE_ERROR", e.message, null) }
                            }
                        }
                    }

                    "getAppVersionInfo" -> {
                        result.success(AppUpdaterManager.getAppVersionInfo(this))
                    }

                    "canInstallPackages" -> {
                        result.success(AppUpdaterManager.canRequestPackageInstalls(this))
                    }

                    "openInstallUnknownAppsSettings" -> {
                        AppUpdaterManager.openUnknownSourcesSettings(this)
                        result.success(true)
                    }

                    "downloadAndInstallUpdate" -> {
                        val url = call.argument<String>("apkUrl") ?: ""
                        if (url.isBlank()) {
                            result.error("INVALID_URL", "APK URL is empty", null)
                            return@setMethodCallHandler
                        }
                        if (!AppUpdaterManager.canRequestPackageInstalls(this)) {
                            result.error("INSTALL_PERMISSION_REQUIRED", "Allow installing updates from Skill Ora", null)
                            return@setMethodCallHandler
                        }
                        bgExecutor.execute {
                            AppUpdaterManager.downloadAndInstallApk(
                                context = this,
                                apkUrl = url,
                                onProgress = { pct, dl, total ->
                                    runOnUiThread {
                                        updateProgressSink?.success(
                                            mapOf(
                                                "status" to "downloading",
                                                "percent" to pct,
                                                "downloadedBytes" to dl,
                                                "totalBytes" to total
                                            )
                                        )
                                    }
                                },
                                onReadyToInstall = {
                                    runOnUiThread {
                                        updateProgressSink?.success(
                                            mapOf("status" to "installing", "percent" to 100)
                                        )
                                    }
                                },
                                onError = { err ->
                                    runOnUiThread {
                                        updateProgressSink?.success(
                                            mapOf("status" to "error", "message" to err)
                                        )
                                    }
                                }
                            )
                        }
                        result.success(true)
                    }

                    "installLocalApk" -> {
                        val path = call.argument<String>("path") ?: ""
                        if (!AppUpdaterManager.canRequestPackageInstalls(this)) {
                            result.error("INSTALL_PERMISSION_REQUIRED", "Allow installing updates from Skill Ora", null)
                            return@setMethodCallHandler
                        }
                        val ok = AppUpdaterManager.installLocalApk(this, path)
                        result.success(ok)
                    }

                    "playSoundEffect" -> {
                        val effect = call.argument<String>("effect") ?: "tap"
                        if (::soundEffectsManager.isInitialized) {
                            soundEffectsManager.play(effect)
                        }
                        result.success(true)
                    }

                    "vibrateLong" -> {
                        triggerLongVibration()
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    @Suppress("DEPRECATION")
    private fun triggerLongVibration() {
        try {
            val vibrator: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                vm?.defaultVibrator
            } else {
                getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            }
            if (vibrator == null || !vibrator.hasVibrator()) return
            val durationMs = 1200L
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                val effect = VibrationEffect.createOneShot(durationMs, VibrationEffect.DEFAULT_AMPLITUDE)
                val attrs = VibrationAttributes.Builder()
                    .setUsage(VibrationAttributes.USAGE_NOTIFICATION)
                    .build()
                vibrator.vibrate(effect, attrs)
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val effect = VibrationEffect.createOneShot(durationMs, VibrationEffect.DEFAULT_AMPLITUDE)
                val attrs = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_NOTIFICATION_EVENT)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                vibrator.vibrate(effect, attrs)
            } else {
                vibrator.vibrate(durationMs)
            }
        } catch (_: Exception) {
        }
    }

    private fun hasNotificationPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
        return ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.POST_NOTIFICATIONS
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun requestMissingRuntimePermissions(result: MethodChannel.Result) {
        val needed = ArrayList<String>()
        if (!ContactsReader.hasContactsPermission(this)) {
            needed.add(Manifest.permission.READ_CONTACTS)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
            !stepCounterManager.hasActivityRecognitionPermission()
        ) {
            needed.add(Manifest.permission.ACTIVITY_RECOGNITION)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            !hasNotificationPermission()
        ) {
            needed.add(Manifest.permission.POST_NOTIFICATIONS)
        }
        if (needed.isEmpty()) {
            result.success(true)
            return
        }
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(this, needed.toTypedArray(), requestCodePermissions)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == requestCodePermissions) {
            if (::stepCounterManager.isInitialized) {
                stepCounterManager.startListening(foreground = true)
                stepEventsSink?.success(stepCounterManager.getTodayStepSummary())
            }
            pendingPermissionResult?.success(true)
            pendingPermissionResult = null
        }
    }

    override fun onDestroy() {
        if (::stepCounterManager.isInitialized) {
            stepCounterManager.stopListening()
        }
        if (::soundEffectsManager.isInitialized) {
            soundEffectsManager.release()
        }
        super.onDestroy()
    }
}
