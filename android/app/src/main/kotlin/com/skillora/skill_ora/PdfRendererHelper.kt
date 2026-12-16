package com.skillora.skill_ora

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.pdf.PdfDocument
import android.graphics.pdf.PdfRenderer
import android.media.ExifInterface
import android.os.ParcelFileDescriptor
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import kotlin.math.max
import kotlin.math.roundToInt

object PdfRendererHelper {

    fun getPageCount(filePath: String): Int {
        val file = File(filePath)
        if (!file.exists()) return 0
        val pfd = ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
        pfd.use { descriptor ->
            PdfRenderer(descriptor).use { renderer ->
                return renderer.pageCount
            }
        }
    }

    fun renderPage(filePath: String, pageIndex: Int, targetWidth: Int): ByteArray? {
        val file = File(filePath)
        if (!file.exists()) return null
        val pfd = ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
        pfd.use { descriptor ->
            PdfRenderer(descriptor).use { renderer ->
                if (pageIndex < 0 || pageIndex >= renderer.pageCount) return null
                renderer.openPage(pageIndex).use { page ->
                    val width = targetWidth.coerceIn(320, 2200)
                    val height = ((width.toFloat() / page.width.toFloat()) * page.height.toFloat()).toInt().coerceAtLeast(1)
                    val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                    val canvas = Canvas(bitmap)
                    canvas.drawColor(Color.WHITE)
                    page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)

                    val out = ByteArrayOutputStream()
                    bitmap.compress(Bitmap.CompressFormat.PNG, 92, out)
                    bitmap.recycle()
                    return out.toByteArray()
                }
            }
        }
    }

    fun createPdfFromImages(imagePaths: List<String>, outputPath: String): Int {
        val outFile = File(outputPath)
        outFile.parentFile?.mkdirs()

        val document = PdfDocument()
        var writtenPages = 0
        try {
            for ((idx, path) in imagePaths.withIndex()) {
                val srcFile = File(path)
                if (!srcFile.exists()) continue

                val decoded = decodeSampledOrientedBitmap(path, maxDimension = 1800) ?: continue
                try {
                    val targetWidth = 1240
                    val scale = targetWidth.toFloat() / decoded.width.toFloat()
                    val targetHeight = max(1, (decoded.height * scale).roundToInt())

                    val pageInfo = PdfDocument.PageInfo.Builder(targetWidth, targetHeight, idx + 1).create()
                    val page = document.startPage(pageInfo)
                    val canvas = page.canvas
                    canvas.drawColor(Color.WHITE)
                    val matrix = Matrix().apply { postScale(scale, scale) }
                    canvas.drawBitmap(decoded, matrix, null)
                    document.finishPage(page)
                    writtenPages++
                } finally {
                    decoded.recycle()
                }
            }

            if (writtenPages == 0) {
                return 0
            }

            FileOutputStream(outFile).use { fos ->
                document.writeTo(fos)
                fos.flush()
            }
            return writtenPages
        } finally {
            document.close()
        }
    }

    private fun decodeSampledOrientedBitmap(path: String, maxDimension: Int): Bitmap? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null

        var sampleSize = 1
        while ((bounds.outWidth / sampleSize) > maxDimension * 2 ||
            (bounds.outHeight / sampleSize) > maxDimension * 2
        ) {
            sampleSize *= 2
        }

        val opts = BitmapFactory.Options().apply {
            inSampleSize = sampleSize
            inPreferredConfig = Bitmap.Config.ARGB_8888
        }
        val raw = BitmapFactory.decodeFile(path, opts) ?: return null

        val rotationDegrees = try {
            val exif = ExifInterface(path)
            when (exif.getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)) {
                ExifInterface.ORIENTATION_ROTATE_90 -> 90f
                ExifInterface.ORIENTATION_ROTATE_180 -> 180f
                ExifInterface.ORIENTATION_ROTATE_270 -> 270f
                else -> 0f
            }
        } catch (_: Exception) {
            0f
        }

        if (rotationDegrees == 0f) return raw
        val matrix = Matrix().apply { postRotate(rotationDegrees) }
        val rotated = Bitmap.createBitmap(raw, 0, 0, raw.width, raw.height, matrix, true)
        if (rotated !== raw) raw.recycle()
        return rotated
    }
}
