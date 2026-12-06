package com.skillora.skill_ora

import android.accessibilityservice.AccessibilityServiceInfo
import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Process
import android.provider.Settings
import android.view.accessibility.AccessibilityManager
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

data class BlockCheckResult(
    val isBlocked: Boolean,
    val reason: String,
    val appName: String
)

data class AppUsageEntry(
    val packageName: String,
    val appName: String,
    val totalMs: Long,
    val longestContinuousMs: Long,
    val currentContinuousMs: Long,
    val launchCount: Int,
    val isSystemApp: Boolean
)

object AppUsageAndBlockerManager {
    private const val PREFS_NAME = "skill_ora_blocker_prefs"
    private const val KEY_MANUAL_BLOCKED = "manual_blocked"
    private const val KEY_TIMED_BLOCKS = "timed_blocks_json"
    private const val KEY_SCHEDULED_BLOCKS = "scheduled_blocks_json"
    private const val KEY_AUTO_BLOCK_ENABLED = "auto_block_enabled"
    private const val KEY_AUTO_BLOCK_MOST_USED = "auto_block_most_used"
    private const val KEY_DAILY_LIMIT_MIN = "daily_limit_minutes"
    private const val KEY_CONTINUOUS_LIMIT_MIN = "continuous_limit_minutes"
    private const val KEY_TOP_MOST_USED_COUNT = "top_most_used_count"
    private const val KEY_AUTO_BLOCKED_REASONS = "auto_blocked_reasons_json"
    private const val KEY_EXEMPT_PACKAGES = "exempt_packages"
    private const val KEY_FOCUS_LOCK_UNTIL = "focus_lock_until_ms"
    private const val KEY_FOCUS_LOCK_PACKAGES = "focus_lock_packages"
    private const val KEY_BLOCKED_ATTEMPTS = "blocked_attempts_today"
    private const val KEY_BLOCKED_ATTEMPTS_DATE = "blocked_attempts_date"
    private const val KEY_LAST_EVAL_MS = "last_auto_eval_ms"

    private val CORE_SAFE_PACKAGES = setOf(
        "com.skillora.skill_ora",
        "com.android.settings",
        "com.android.systemui",
        "com.android.dialer",
        "com.google.android.dialer",
        "com.samsung.android.dialer",
        "com.android.contacts",
        "com.google.android.contacts",
        "com.android.emergency",
        "com.android.phone",
        "com.android.packageinstaller",
        "com.google.android.packageinstaller",
        "com.android.permissioncontroller",
        "com.google.android.permissioncontroller"
    )

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun hasUsageStatsPermission(context: Context): Boolean {
        return try {
            val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                appOps.unsafeCheckOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName
                )
            } else {
                @Suppress("DEPRECATION")
                appOps.checkOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName
                )
            }
            mode == AppOpsManager.MODE_ALLOWED
        } catch (_: Exception) {
            false
        }
    }

    fun isAccessibilityServiceEnabled(context: Context): Boolean {
        try {
            val am = context.getSystemService(Context.ACCESSIBILITY_SERVICE) as? AccessibilityManager
            val enabledList = am?.getEnabledAccessibilityServiceList(
                AccessibilityServiceInfo.FEEDBACK_ALL_MASK
            )
            if (enabledList != null) {
                val targetName = AppBlockerAccessibilityService::class.java.name
                val matched = enabledList.any { info ->
                    val si = info.resolveInfo?.serviceInfo
                    si != null &&
                        si.packageName.equals(context.packageName, ignoreCase = true) &&
                        si.name.equals(targetName, ignoreCase = true)
                }
                if (matched) return true
            }
        } catch (_: Exception) {
        }

        val expectedService = "${context.packageName}/${AppBlockerAccessibilityService::class.java.name}"
        val expectedShort = "${context.packageName}/.${AppBlockerAccessibilityService::class.java.simpleName}"
        val enabledServices = Settings.Secure.getString(
            context.contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        return enabledServices.split(":").any {
            it.equals(expectedService, ignoreCase = true) ||
                it.equals(expectedShort, ignoreCase = true)
        }
    }

    fun openUsageStatsSettings(context: Context) {
        val pkgIntent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
            data = Uri.fromParts("package", context.packageName, null)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        try {
            context.startActivity(pkgIntent)
            return
        } catch (_: Exception) {
        }
        try {
            val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
        } catch (_: Exception) {
            openAppDetailsSettings(context)
        }
    }

    fun openAccessibilitySettings(context: Context) {
        try {
            val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
        } catch (_: Exception) {
            try {
                context.startActivity(
                    Intent(Settings.ACTION_SETTINGS).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                )
            } catch (_: Exception) {
                openAppDetailsSettings(context)
            }
        }
    }

    fun openAppDetailsSettings(context: Context) {
        try {
            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.fromParts("package", context.packageName, null)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
        } catch (_: Exception) {
        }
    }

    private fun getDefaultLauncherPackages(context: Context): Set<String> {
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val resolves = context.packageManager.queryIntentActivities(intent, PackageManager.MATCH_DEFAULT_ONLY)
        return resolves.mapNotNull { it.activityInfo?.packageName }.toSet()
    }

    fun isExemptPackage(context: Context, packageName: String): Boolean {
        if (CORE_SAFE_PACKAGES.contains(packageName)) return true
        if (getDefaultLauncherPackages(context).contains(packageName)) return true
        val userExempt = prefs(context).getStringSet(KEY_EXEMPT_PACKAGES, emptySet()) ?: emptySet()
        return userExempt.contains(packageName)
    }

    fun getAppLabel(context: Context, packageName: String): String {
        return try {
            val pm = context.packageManager
            val info = pm.getApplicationInfo(packageName, 0)
            pm.getApplicationLabel(info).toString()
        } catch (_: Exception) {
            packageName
        }
    }

    fun getInstalledLaunchableApps(context: Context): List<Map<String, Any>> {
        val pm = context.packageManager
        val mainIntent = Intent(Intent.ACTION_MAIN, null).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val apps = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.queryIntentActivities(
                    mainIntent,
                    PackageManager.ResolveInfoFlags.of(PackageManager.MATCH_ALL.toLong())
                )
            } else {
                @Suppress("DEPRECATION")
                pm.queryIntentActivities(mainIntent, PackageManager.MATCH_ALL)
            }
        } catch (_: Exception) {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(mainIntent, 0)
        }
        val seen = HashSet<String>()
        val result = ArrayList<Map<String, Any>>()
        val launchers = getDefaultLauncherPackages(context)

        for (resolve in apps) {
            val pkg = resolve.activityInfo?.packageName ?: continue
            if (!seen.add(pkg)) continue
            if (CORE_SAFE_PACKAGES.contains(pkg) || launchers.contains(pkg)) continue

            val appInfo = resolve.activityInfo.applicationInfo
            val isSystem = (appInfo.flags and ApplicationInfo.FLAG_SYSTEM) != 0 &&
                (appInfo.flags and ApplicationInfo.FLAG_UPDATED_SYSTEM_APP) == 0
            val label = try {
                resolve.loadLabel(pm).toString()
            } catch (_: Exception) {
                getAppLabel(context, pkg)
            }
            result.add(
                mapOf(
                    "packageName" to pkg,
                    "appName" to label,
                    "isSystemApp" to isSystem
                )
            )
        }

        // Fallback on OEM ROMs that restrict queryIntentActivities
        try {
            val installed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getInstalledApplications(
                    PackageManager.ApplicationInfoFlags.of(PackageManager.MATCH_ALL.toLong())
                )
            } else {
                @Suppress("DEPRECATION")
                pm.getInstalledApplications(PackageManager.GET_META_DATA)
            }
            for (appInfo in installed) {
                val pkg = appInfo.packageName ?: continue
                if (seen.contains(pkg) || CORE_SAFE_PACKAGES.contains(pkg) || launchers.contains(pkg)) {
                    continue
                }
                if (pm.getLaunchIntentForPackage(pkg) == null) continue
                seen.add(pkg)
                val isSystem = (appInfo.flags and ApplicationInfo.FLAG_SYSTEM) != 0 &&
                    (appInfo.flags and ApplicationInfo.FLAG_UPDATED_SYSTEM_APP) == 0
                val label = try {
                    pm.getApplicationLabel(appInfo).toString()
                } catch (_: Exception) {
                    pkg
                }
                result.add(
                    mapOf(
                        "packageName" to pkg,
                        "appName" to label,
                        "isSystemApp" to isSystem
                    )
                )
            }
        } catch (_: Exception) {
        }

        result.sortBy { (it["appName"] as String).lowercase(Locale.getDefault()) }
        return result
    }

    fun getTodayUsageEntries(context: Context): List<AppUsageEntry> {
        if (!hasUsageStatsPermission(context)) return emptyList()
        val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val now = System.currentTimeMillis()
        val cal = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val startOfDay = cal.timeInMillis

        val totalMsMap = HashMap<String, Long>()
        val longestContinuousMap = HashMap<String, Long>()
        val launchCountMap = HashMap<String, Int>()
        val activeStartMap = HashMap<String, Long>()
        var currentForegroundPkg: String? = null
        var currentContinuousStart: Long = 0L

        val events = usm.queryEvents(startOfDay, now)
        val event = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            val pkg = event.packageName ?: continue
            val ts = event.timeStamp
            val type = event.eventType

            val isResume = type == UsageEvents.Event.ACTIVITY_RESUMED ||
                @Suppress("DEPRECATION") (type == UsageEvents.Event.MOVE_TO_FOREGROUND)
            val isPause = type == UsageEvents.Event.ACTIVITY_PAUSED ||
                @Suppress("DEPRECATION") (type == UsageEvents.Event.MOVE_TO_BACKGROUND) ||
                type == UsageEvents.Event.ACTIVITY_STOPPED

            if (isResume) {
                if (!activeStartMap.containsKey(pkg)) {
                    activeStartMap[pkg] = ts
                    launchCountMap[pkg] = (launchCountMap[pkg] ?: 0) + 1
                }
                if (currentForegroundPkg != pkg) {
                    currentForegroundPkg = pkg
                    currentContinuousStart = ts
                }
            } else if (isPause) {
                val started = activeStartMap.remove(pkg)
                if (started != null && ts > started) {
                    val delta = ts - started
                    totalMsMap[pkg] = (totalMsMap[pkg] ?: 0L) + delta
                    val prevLongest = longestContinuousMap[pkg] ?: 0L
                    if (delta > prevLongest) {
                        longestContinuousMap[pkg] = delta
                    }
                }
                if (currentForegroundPkg == pkg) {
                    currentForegroundPkg = null
                    currentContinuousStart = 0L
                }
            }
        }

        // Account for currently open foreground app
        for ((pkg, started) in activeStartMap) {
            if (now > started) {
                val delta = now - started
                totalMsMap[pkg] = (totalMsMap[pkg] ?: 0L) + delta
                val prevLongest = longestContinuousMap[pkg] ?: 0L
                if (delta > prevLongest) {
                    longestContinuousMap[pkg] = delta
                }
            }
        }

        // Supplement from daily UsageStats on OEMs (MIUI, Vivo, Oppo) that batch or omit events
        try {
            val dailyStats = usm.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, startOfDay, now)
            for (s in dailyStats) {
                val pkg = s.packageName ?: continue
                val fgMs = s.totalTimeInForeground
                if (fgMs > (totalMsMap[pkg] ?: 0L)) {
                    totalMsMap[pkg] = fgMs
                }
            }
        } catch (_: Exception) {
        }

        val pm = context.packageManager
        val launchers = getDefaultLauncherPackages(context)
        val entries = ArrayList<AppUsageEntry>()
        for ((pkg, totalMs) in totalMsMap) {
            if (totalMs < 5000L) continue
            if (launchers.contains(pkg) || pkg == "com.android.systemui") continue
            val isSys = try {
                val info = pm.getApplicationInfo(pkg, 0)
                (info.flags and ApplicationInfo.FLAG_SYSTEM) != 0 &&
                    (info.flags and ApplicationInfo.FLAG_UPDATED_SYSTEM_APP) == 0
            } catch (_: Exception) {
                false
            }
            val currentCont = if (currentForegroundPkg == pkg && currentContinuousStart > 0L) {
                now - currentContinuousStart
            } else {
                0L
            }
            entries.add(
                AppUsageEntry(
                    packageName = pkg,
                    appName = getAppLabel(context, pkg),
                    totalMs = totalMs,
                    longestContinuousMs = maxOf(longestContinuousMap[pkg] ?: 0L, currentCont),
                    currentContinuousMs = currentCont,
                    launchCount = launchCountMap[pkg] ?: 1,
                    isSystemApp = isSys
                )
            )
        }
        entries.sortByDescending { it.totalMs }
        return entries
    }

    fun getScreenTimeReport(context: Context): Map<String, Any> {
        val hasPerm = hasUsageStatsPermission(context)
        if (!hasPerm) {
            return mapOf(
                "hasPermission" to false,
                "totalMinutes" to 0,
                "apps" to emptyList<Map<String, Any>>(),
                "weeklyMinutes" to emptyList<Map<String, Any>>(),
                "autoBlockedPackages" to emptyList<String>()
            )
        }

        val entries = getTodayUsageEntries(context)
        val autoReasons = evaluateAutoAddictionBlocking(context, entries)
        val totalMs = entries.filter { it.packageName != context.packageName }.sumOf { it.totalMs }

        val appsList = entries.take(40).map { entry ->
            mapOf(
                "packageName" to entry.packageName,
                "appName" to entry.appName,
                "totalMinutes" to (entry.totalMs / 60000L).toInt(),
                "totalSeconds" to (entry.totalMs / 1000L).toInt(),
                "longestContinuousMinutes" to (entry.longestContinuousMs / 60000L).toInt(),
                "launchCount" to entry.launchCount,
                "isSystemApp" to entry.isSystemApp,
                "isAutoBlocked" to autoReasons.containsKey(entry.packageName),
                "autoBlockReason" to (autoReasons[entry.packageName] ?: "")
            )
        }

        val weekly = getWeeklyScreenTimeTotals(context)
        return mapOf(
            "hasPermission" to true,
            "totalMinutes" to (totalMs / 60000L).toInt(),
            "apps" to appsList,
            "weeklyMinutes" to weekly,
            "autoBlockedPackages" to autoReasons.keys.toList(),
            "blockedAttemptsToday" to getBlockedAttemptsToday(context)
        )
    }

    private fun getWeeklyScreenTimeTotals(context: Context): List<Map<String, Any>> {
        val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val result = ArrayList<Map<String, Any>>()
        val dayFmt = SimpleDateFormat("EEE", Locale.getDefault())
        val dateFmt = SimpleDateFormat("yyyy-MM-dd", Locale.getDefault())
        val launchers = getDefaultLauncherPackages(context)

        for (offset in 6 downTo 0) {
            val calStart = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_YEAR, -offset)
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val start = calStart.timeInMillis
            val end = if (offset == 0) System.currentTimeMillis() else start + 86_400_000L - 1L
            val stats = usm.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, start, end)
            var sumMs = 0L
            for (s in stats) {
                if (s.packageName != context.packageName &&
                    !launchers.contains(s.packageName) &&
                    s.packageName != "com.android.systemui"
                ) {
                    sumMs += s.totalTimeInForeground
                }
            }
            result.add(
                mapOf(
                    "date" to dateFmt.format(Date(start)),
                    "dayLabel" to dayFmt.format(Date(start)),
                    "minutes" to (sumMs / 60000L).toInt()
                )
            )
        }
        return result
    }

    fun evaluateAutoAddictionBlocking(
        context: Context,
        precomputedEntries: List<AppUsageEntry>? = null
    ): Map<String, String> {
        val p = prefs(context)
        val autoEnabled = p.getBoolean(KEY_AUTO_BLOCK_ENABLED, true)
        if (!autoEnabled || !hasUsageStatsPermission(context)) {
            p.edit().putString(KEY_AUTO_BLOCKED_REASONS, "{}").apply()
            return emptyMap()
        }

        val dailyLimitMin = p.getInt(KEY_DAILY_LIMIT_MIN, 150)
        val continuousLimitMin = p.getInt(KEY_CONTINUOUS_LIMIT_MIN, 60)
        val blockMostUsed = p.getBoolean(KEY_AUTO_BLOCK_MOST_USED, true)
        val topCount = p.getInt(KEY_TOP_MOST_USED_COUNT, 2)

        val entries = precomputedEntries ?: getTodayUsageEntries(context)
        val reasons = HashMap<String, String>()
        val candidates = entries.filter { !isExemptPackage(context, it.packageName) && !it.isSystemApp }

        for (entry in candidates) {
            val totalMin = (entry.totalMs / 60000L).toInt()
            val contMin = (entry.longestContinuousMs / 60000L).toInt()
            if (totalMin >= dailyLimitMin) {
                reasons[entry.packageName] =
                    "Addiction guard: ${formatMinutes(totalMin)} used today (limit ${formatMinutes(dailyLimitMin)})"
            } else if (contMin >= continuousLimitMin) {
                reasons[entry.packageName] =
                    "Binge guard: ${formatMinutes(contMin)} continuous session (limit ${formatMinutes(continuousLimitMin)})"
            }
        }

        if (blockMostUsed) {
            // Also detect top most-used addictive apps once they cross a noticeable engagement floor (>= 45m)
            val floorMin = minOf(45, dailyLimitMin)
            var addedTop = 0
            for (entry in candidates) {
                if (addedTop >= topCount) break
                val totalMin = (entry.totalMs / 60000L).toInt()
                if (totalMin >= floorMin) {
                    if (!reasons.containsKey(entry.packageName)) {
                        reasons[entry.packageName] =
                            "Most-used app auto-block: #${addedTop + 1} used today (${formatMinutes(totalMin)})"
                    }
                    addedTop++
                }
            }
        }

        val json = JSONObject()
        for ((k, v) in reasons) {
            json.put(k, v)
        }
        p.edit()
            .putString(KEY_AUTO_BLOCKED_REASONS, json.toString())
            .putLong(KEY_LAST_EVAL_MS, System.currentTimeMillis())
            .apply()
        return reasons
    }

    fun syncBlockerConfig(context: Context, args: Map<String, Any?>) {
        val p = prefs(context).edit()

        @Suppress("UNCHECKED_CAST")
        val manual = (args["manualBlockedPackages"] as? List<String>)?.toSet() ?: emptySet()
        p.putStringSet(KEY_MANUAL_BLOCKED, manual)

        @Suppress("UNCHECKED_CAST")
        val exempt = (args["exemptPackages"] as? List<String>)?.toSet() ?: emptySet()
        p.putStringSet(KEY_EXEMPT_PACKAGES, exempt)

        @Suppress("UNCHECKED_CAST")
        val timedMap = args["timedBlocks"] as? Map<String, Any?> ?: emptyMap()
        val timedJson = JSONObject()
        for ((pkg, ts) in timedMap) {
            val ms = (ts as? Number)?.toLong() ?: continue
            if (ms > System.currentTimeMillis()) {
                timedJson.put(pkg, ms)
            }
        }
        p.putString(KEY_TIMED_BLOCKS, timedJson.toString())

        @Suppress("UNCHECKED_CAST")
        val schedules = args["scheduledBlocks"] as? List<Map<String, Any?>> ?: emptyList()
        val schedArr = JSONArray()
        for (rule in schedules) {
            val obj = JSONObject()
            obj.put("id", rule["id"]?.toString() ?: "")
            obj.put("label", rule["label"]?.toString() ?: "Focus Block")
            obj.put("enabled", (rule["enabled"] as? Boolean) ?: true)
            obj.put("startMinutes", (rule["startMinutes"] as? Number)?.toInt() ?: 0)
            obj.put("endMinutes", (rule["endMinutes"] as? Number)?.toInt() ?: 0)
            val pkgsArr = JSONArray()
            @Suppress("UNCHECKED_CAST")
            (rule["packages"] as? List<String>)?.forEach { pkgsArr.put(it) }
            obj.put("packages", pkgsArr)
            val daysArr = JSONArray()
            @Suppress("UNCHECKED_CAST")
            (rule["daysOfWeek"] as? List<Number>)?.forEach { daysArr.put(it.toInt()) }
            obj.put("daysOfWeek", daysArr)
            schedArr.put(obj)
        }
        p.putString(KEY_SCHEDULED_BLOCKS, schedArr.toString())

        p.putBoolean(KEY_AUTO_BLOCK_ENABLED, (args["autoBlockEnabled"] as? Boolean) ?: true)
        p.putBoolean(KEY_AUTO_BLOCK_MOST_USED, (args["autoBlockMostUsed"] as? Boolean) ?: true)
        p.putInt(KEY_DAILY_LIMIT_MIN, (args["dailyLimitMinutes"] as? Number)?.toInt() ?: 150)
        p.putInt(KEY_CONTINUOUS_LIMIT_MIN, (args["continuousLimitMinutes"] as? Number)?.toInt() ?: 60)
        p.putInt(KEY_TOP_MOST_USED_COUNT, (args["topMostUsedCount"] as? Number)?.toInt() ?: 2)

        val focusUntil = (args["focusLockUntilMs"] as? Number)?.toLong() ?: 0L
        p.putLong(KEY_FOCUS_LOCK_UNTIL, focusUntil)
        @Suppress("UNCHECKED_CAST")
        val focusPkgs = (args["focusLockPackages"] as? List<String>)?.toSet() ?: emptySet()
        p.putStringSet(KEY_FOCUS_LOCK_PACKAGES, focusPkgs)

        p.apply()
        evaluateAutoAddictionBlocking(context)
    }

    fun checkPackageBlockStatus(context: Context, packageName: String): BlockCheckResult {
        if (isExemptPackage(context, packageName)) {
            return BlockCheckResult(false, "", getAppLabel(context, packageName))
        }

        val p = prefs(context)
        val now = System.currentTimeMillis()
        val appLabel = getAppLabel(context, packageName)

        // Periodically refresh auto-addiction detection when switching apps (every 20 seconds)
        val lastEval = p.getLong(KEY_LAST_EVAL_MS, 0L)
        if (now - lastEval > 20_000L && hasUsageStatsPermission(context)) {
            evaluateAutoAddictionBlocking(context)
        }

        // 1. Active Deep Focus Lock-In session
        val focusUntil = p.getLong(KEY_FOCUS_LOCK_UNTIL, 0L)
        if (focusUntil > now) {
            val focusPkgs = p.getStringSet(KEY_FOCUS_LOCK_PACKAGES, emptySet()) ?: emptySet()
            if (focusPkgs.isEmpty() || focusPkgs.contains(packageName)) {
                val remMin = ((focusUntil - now) / 60000L).toInt().coerceAtLeast(1)
                return BlockCheckResult(true, "Deep Focus session active (${remMin}m left)", appLabel)
            }
        }

        // 2. Manual permanent block
        val manual = p.getStringSet(KEY_MANUAL_BLOCKED, emptySet()) ?: emptySet()
        if (manual.contains(packageName)) {
            return BlockCheckResult(true, "Blocked in Skill Ora Focus Shield", appLabel)
        }

        // 3. Timed block
        val timedJsonStr = p.getString(KEY_TIMED_BLOCKS, "{}") ?: "{}"
        try {
            val timedObj = JSONObject(timedJsonStr)
            if (timedObj.has(packageName)) {
                val until = timedObj.getLong(packageName)
                if (until > now) {
                    val remMin = ((until - now) / 60000L).toInt().coerceAtLeast(1)
                    return BlockCheckResult(true, "Timed block active (${formatMinutes(remMin)} remaining)", appLabel)
                }
            }
        } catch (_: Exception) {
        }

        // 4. Scheduled time windows
        val schedStr = p.getString(KEY_SCHEDULED_BLOCKS, "[]") ?: "[]"
        try {
            val cal = Calendar.getInstance()
            val curMinute = cal.get(Calendar.HOUR_OF_DAY) * 60 + cal.get(Calendar.MINUTE)
            // Dart weekday: Mon=1..Sun=7; Calendar.DAY_OF_WEEK: Sun=1, Mon=2..Sat=7
            val calDow = cal.get(Calendar.DAY_OF_WEEK)
            val dartDow = if (calDow == Calendar.SUNDAY) 7 else calDow - 1

            val arr = JSONArray(schedStr)
            for (i in 0 until arr.length()) {
                val obj = arr.getJSONObject(i)
                if (!obj.optBoolean("enabled", true)) continue
                val pkgs = obj.optJSONArray("packages") ?: continue
                var pkgMatched = false
                for (j in 0 until pkgs.length()) {
                    if (pkgs.getString(j) == packageName) {
                        pkgMatched = true
                        break
                    }
                }
                if (!pkgMatched) continue

                val days = obj.optJSONArray("daysOfWeek")
                var dayMatched = days == null || days.length() == 0
                if (days != null && days.length() > 0) {
                    for (j in 0 until days.length()) {
                        if (days.getInt(j) == dartDow) {
                            dayMatched = true
                            break
                        }
                    }
                }
                if (!dayMatched) continue

                val startMin = obj.optInt("startMinutes", 0)
                val endMin = obj.optInt("endMinutes", 0)
                val inWindow = if (startMin <= endMin) {
                    curMinute in startMin until endMin
                } else {
                    curMinute >= startMin || curMinute < endMin
                }
                if (inWindow) {
                    val label = obj.optString("label", "Scheduled Focus Window")
                    return BlockCheckResult(true, "Schedule: $label", appLabel)
                }
            }
        } catch (_: Exception) {
        }

        // 5. Auto-detected addictive / most-used apps
        val autoJsonStr = p.getString(KEY_AUTO_BLOCKED_REASONS, "{}") ?: "{}"
        try {
            val autoObj = JSONObject(autoJsonStr)
            if (autoObj.has(packageName)) {
                return BlockCheckResult(true, autoObj.getString(packageName), appLabel)
            }
        } catch (_: Exception) {
        }

        return BlockCheckResult(false, "", appLabel)
    }

    fun recordBlockedAttempt(context: Context) {
        val p = prefs(context)
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.getDefault()).format(Date())
        val savedDate = p.getString(KEY_BLOCKED_ATTEMPTS_DATE, "")
        val count = if (savedDate == today) p.getInt(KEY_BLOCKED_ATTEMPTS, 0) + 1 else 1
        p.edit()
            .putString(KEY_BLOCKED_ATTEMPTS_DATE, today)
            .putInt(KEY_BLOCKED_ATTEMPTS, count)
            .apply()
    }

    fun getBlockedAttemptsToday(context: Context): Int {
        val p = prefs(context)
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.getDefault()).format(Date())
        return if (p.getString(KEY_BLOCKED_ATTEMPTS_DATE, "") == today) {
            p.getInt(KEY_BLOCKED_ATTEMPTS, 0)
        } else {
            0
        }
    }

    private fun formatMinutes(minutes: Int): String {
        val h = minutes / 60
        val m = minutes % 60
        return when {
            h > 0 && m > 0 -> "${h}h ${m}m"
            h > 0 -> "${h}h"
            else -> "${m}m"
        }
    }
}
