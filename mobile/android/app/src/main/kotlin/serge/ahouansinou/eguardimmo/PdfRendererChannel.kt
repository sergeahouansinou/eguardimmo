package serge.ahouansinou.eguardimmo

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors

class PdfRendererChannel(private val context: Context) {
    private val executor = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, NAME).setMethodCallHandler { call, result ->
            val path = call.argument<String>("path")
            val file = path?.let { allowed(it) }
            if (file == null) {
                result.error("unreadable", "Document illisible", null)
                return@setMethodCallHandler
            }
            executor.execute { run(call, file, result) }
        }
    }

    private fun allowed(path: String): File? {
        val file = File(path).canonicalFile
        val root = context.cacheDir.canonicalFile
        return if (file.path.startsWith(root.path + File.separator) && file.isFile) file else null
    }

    private fun run(call: MethodCall, file: File, result: MethodChannel.Result) {
        try {
            val fd = ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
            try {
                val renderer = PdfRenderer(fd)
                try {
                    when (call.method) {
                        "info" -> reply(result, info(renderer))
                        "render" -> reply(
                            result,
                            render(
                                renderer,
                                call.argument<Int>("page") ?: -1,
                                call.argument<Int>("width") ?: 0,
                            ),
                        )
                        else -> main.post { result.notImplemented() }
                    }
                } finally {
                    renderer.close()
                }
            } finally {
                fd.close()
            }
        } catch (error: SecurityException) {
            fail(result, "locked", "Document protégé")
        } catch (error: IOException) {
            fail(result, "unreadable", "Document illisible")
        } catch (error: IllegalArgumentException) {
            fail(result, "unreadable", "Document illisible")
        } catch (error: IllegalStateException) {
            fail(result, "unreadable", "Document illisible")
        }
    }

    private fun info(renderer: PdfRenderer): Map<String, Any> {
        val count = minOf(renderer.pageCount, MAX_PAGES)
        val sizes = (0 until count).map { index ->
            val page = renderer.openPage(index)
            try {
                listOf(page.width.toDouble(), page.height.toDouble())
            } finally {
                page.close()
            }
        }
        return mapOf("pages" to count, "sizes" to sizes)
    }

    private fun render(renderer: PdfRenderer, index: Int, width: Int): ByteArray {
        if (index < 0 || index >= renderer.pageCount) throw IllegalArgumentException("page")
        val page = renderer.openPage(index)
        try {
            val target = width.coerceIn(64, MAX_WIDTH)
            val height = (target.toLong() * page.height / page.width).toInt().coerceAtLeast(1)
            val bitmap = Bitmap.createBitmap(target, height, Bitmap.Config.ARGB_8888)
            bitmap.eraseColor(Color.WHITE)
            page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
            val out = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
            bitmap.recycle()
            return out.toByteArray()
        } finally {
            page.close()
        }
    }

    private fun reply(result: MethodChannel.Result, value: Any) {
        main.post { result.success(value) }
    }

    private fun fail(result: MethodChannel.Result, code: String, message: String) {
        main.post { result.error(code, message, null) }
    }

    private companion object {
        const val NAME = "eguardimmo/pdf"
        const val MAX_WIDTH = 2400
        const val MAX_PAGES = 500
    }
}
