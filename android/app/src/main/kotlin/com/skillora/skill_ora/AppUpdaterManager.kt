package com.skillora.skill_ora

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.net.HttpURLConnection
import java.net.URL

object AppUpdaterManager {

    fun getAppVersionInfo(context: Context): Map<String, Any> {
        val pm = context.packageManager
        val info = pm.getPackageInfo(context.packageName, 0)
        val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.longVersionCode.toInt()
        } else {
            @Suppress("DEPRECATION")
            info.versionCode
        }
        return mapOf(
            "versionName" to (info.versionName ?: "1.0.0"),
            "versionCode" to versionCode
        )
    }

    fun canRequestPackageInstalls(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return true
        return context.packageManager.canRequestPackageInstalls()
    }

    fun openUnknownSourcesSettings(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:${context.packageName}")
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
        }
    }

    fun downloadAndInstallApk(
        context: Context,
        apkUrl: String,
        onProgress: (percent: Int, downloadedBytes: Long, totalBytes: Long) -> Unit,
        onReadyToInstall: () -> Unit,
        onError: (String) -> Unit
    ) {
        try {
            val updatesDir = File(context.cacheDir, "updates").apply {
                if (!exists()) mkdirs()
            }
            val targetApk = File(updatesDir, "skill_ora_update.apk")
            if (targetApk.exists()) targetApk.delete()

            var currentUrl = apkUrl
            var connection: HttpURLConnection? = null
            var redirects = 0
            while (redirects < 6) {
                val url = URL(currentUrl)
                val conn = (url.openConnection() as HttpURLConnection).apply {
                    instanceFollowRedirects = true
                    connectTimeout = 15_000
                    readTimeout = 30_000
                    setRequestProperty("User-Agent", "SkillOra-Updater/1.0")
                }
                val code = conn.responseCode
                if (code in 300..399) {
                    val loc = conn.getHeaderField("Location")
                    conn.disconnect()
                    if (loc.isNullOrBlank()) break
                    currentUrl = loc
                    redirects++
                } else {
                    connection = conn
                    break
                }
            }

            if (connection == null) {
                onError("Could not connect to update server.")
                return
            }

            val status = connection.responseCode
            if (status !in 200..299) {
                connection.disconnect()
                onError("Update download failed (HTTP $status).")
                return
            }

            val totalBytes = connection.contentLengthLong.coerceAtLeast(-1L)
            var downloadedBytes = 0L
            var lastReportedPct = -1

            connection.inputStream.use { input ->
                FileOutputStream(targetApk).use { output ->
                    val buffer = ByteArray(16 * 1024)
                    while (true) {
                        val read = input.read(buffer)
                        if (read == -1) break
                        output.write(buffer, 0, read)
                        downloadedBytes += read
                        val pct = if (totalBytes > 0) {
                            ((downloadedBytes * 100L) / totalBytes).toInt().coerceIn(0, 100)
                        } else {
                            0
                        }
                        if (pct != lastReportedPct) {
                            lastReportedPct = pct
                            onProgress(pct, downloadedBytes, totalBytes)
                        }
                    }
                    output.flush()
                }
            }
            connection.disconnect()

            if (!isValidApkFile(targetApk)) {
                targetApk.delete()
                onError("Downloaded file is not a valid Android APK.")
                return
            }

            onProgress(100, downloadedBytes, totalBytes)
            onReadyToInstall()
            launchApkInstaller(context, targetApk)
        } catch (e: Exception) {
            onError(e.message ?: "Failed to download update.")
        }
    }

    fun installLocalApk(context: Context, sourcePath: String): Boolean {
        val src = File(sourcePath)
        if (!src.exists() || !isValidApkFile(src)) return false
        val updatesDir = File(context.cacheDir, "updates").apply {
            if (!exists()) mkdirs()
        }
        val dest = File(updatesDir, "skill_ora_update.apk")
        FileInputStream(src).use { input ->
            FileOutputStream(dest).use { output ->
                input.copyTo(output)
            }
        }
        launchApkInstaller(context, dest)
        return true
    }

    private fun isValidApkFile(file: File): Boolean {
        if (!file.exists() || file.length() < 1024) return false
        return try {
            FileInputStream(file).use { fis ->
                val header = ByteArray(2)
                fis.read(header) == 2 && header[0] == 'P'.code.toByte() && header[1] == 'K'.code.toByte()
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun launchApkInstaller(context: Context, apkFile: File) {
        val uri = FileProvider.getUriForFile(
            context,
            "${context.packageName}.fileprovider",
            apkFile
        )
        val installIntent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_GRANT_READ_URI_PERMISSION
            )
        }
        context.startActivity(installIntent)
    }
}
