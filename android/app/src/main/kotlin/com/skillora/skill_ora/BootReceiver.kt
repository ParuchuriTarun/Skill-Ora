package com.skillora.skill_ora

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.UserManager

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_LOCKED_BOOT_COMPLETED
        ) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                val um = context.getSystemService(Context.USER_SERVICE) as? UserManager
                if (um != null && !um.isUserUnlocked) return
            }
            try {
                AlarmScheduler.rescheduleAllFromPrefs(context)
            } catch (_: Exception) {
            }
        }
    }
}
