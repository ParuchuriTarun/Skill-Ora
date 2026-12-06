package com.skillora.skill_ora

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.view.accessibility.AccessibilityEvent

class AppBlockerAccessibilityService : AccessibilityService() {

    private val handler = Handler(Looper.getMainLooper())
    private var lastBlockedPkg: String? = null
    private var lastBlockedAt: Long = 0L

    private val periodicCheckRunnable = object : Runnable {
        override fun run() {
            try {
                if (AppUsageAndBlockerManager.hasUsageStatsPermission(this@AppBlockerAccessibilityService)) {
                    AppUsageAndBlockerManager.evaluateAutoAddictionBlocking(this@AppBlockerAccessibilityService)
                }
                val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager
                if (pm == null || pm.isInteractive) {
                    val activePkg = rootInActiveWindow?.packageName?.toString()
                    if (!activePkg.isNullOrEmpty() && activePkg != packageName) {
                        enforceBlockIfNeeded(activePkg, fromPoll = true)
                    }
                }
            } catch (_: Exception) {
            }
            handler.postDelayed(this, 3_000L)
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        handler.removeCallbacks(periodicCheckRunnable)
        handler.postDelayed(periodicCheckRunnable, 3_000L)
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED &&
            event.eventType != AccessibilityEvent.TYPE_WINDOWS_CHANGED
        ) {
            return
        }

        val pkg = event.packageName?.toString()
            ?: rootInActiveWindow?.packageName?.toString()
            ?: return
        if (pkg == packageName) return

        enforceBlockIfNeeded(pkg, fromPoll = false)
    }

    private fun enforceBlockIfNeeded(pkg: String, fromPoll: Boolean) {
        val status = AppUsageAndBlockerManager.checkPackageBlockStatus(this, pkg)
        if (!status.isBlocked) return

        val now = System.currentTimeMillis()
        val cooldown = if (fromPoll) 2500L else 1000L
        if (pkg == lastBlockedPkg && now - lastBlockedAt < cooldown) {
            return
        }
        lastBlockedPkg = pkg
        lastBlockedAt = now

        AppUsageAndBlockerManager.recordBlockedAttempt(this)

        val blockIntent = Intent(this, BlockedAppActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_REORDER_TO_FRONT
            )
            putExtra("blocked_package", pkg)
            putExtra("blocked_app_name", status.appName)
            putExtra("blocked_reason", status.reason)
        }
        try {
            startActivity(blockIntent)
        } catch (_: Exception) {
            performGlobalAction(GLOBAL_ACTION_HOME)
            return
        }

        // Fallback for OEM ROMs (MIUI/HyperOS, ColorOS, Funtouch) that block background activity popups
        handler.postDelayed({
            try {
                val stillActive = rootInActiveWindow?.packageName?.toString()
                if (stillActive == pkg) {
                    performGlobalAction(GLOBAL_ACTION_HOME)
                }
            } catch (_: Exception) {
            }
        }, 650L)
    }

    override fun onInterrupt() {
        handler.removeCallbacks(periodicCheckRunnable)
    }

    override fun onDestroy() {
        handler.removeCallbacks(periodicCheckRunnable)
        super.onDestroy()
    }
}
