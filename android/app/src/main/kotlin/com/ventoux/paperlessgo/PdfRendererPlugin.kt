package com.ventoux.paperlessgo

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.Executors

class PdfRendererPlugin {
    companion object {
        private const val CHANNEL = "com.ventoux.paperlessgo/pdf_renderer"

        /**
         * One thread for the whole process: rendering would freeze the app on
         * the main thread, and a PdfRenderer must not be used by two at once.
         */
        private val renderThread = Executors.newSingleThreadExecutor { task ->
            Thread(task, "pdf-renderer")
        }

        private val mainThread = Handler(Looper.getMainLooper())

        fun register(flutterEngine: FlutterEngine) {
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
                .setMethodCallHandler { call, result ->
                    if (call.method != "renderPages" && call.method != "getPageCount") {
                        result.notImplemented()
                        return@setMethodCallHandler
                    }
                    val filePath = call.argument<String>("filePath")
                    if (filePath == null) {
                        result.error("INVALID_ARGS", "filePath required", null)
                        return@setMethodCallHandler
                    }
                    val scale = call.argument<Double>("scale") ?: 1.0
                    renderThread.execute {
                        answer(result) {
                            if (call.method == "renderPages") {
                                renderPages(filePath, scale.toFloat())
                            } else {
                                getPageCount(filePath)
                            }
                        }
                    }
                }
        }

        /** Does [work] on this thread, and answers on the main thread. */
        private fun answer(result: MethodChannel.Result, work: () -> Any) {
            try {
                val value = work()
                mainThread.post { result.success(value) }
            } catch (e: Exception) {
                mainThread.post { result.error("RENDER_ERROR", e.message, null) }
            } catch (e: OutOfMemoryError) {
                // A large page or a long document. Unanswered, Dart would wait
                // for ever.
                mainThread.post { result.error("RENDER_ERROR", e.message, null) }
            }
        }

        /** Opens the PDF for [block], and closes it however that ends. */
        private fun <T> withRenderer(filePath: String, block: (PdfRenderer) -> T): T =
            ParcelFileDescriptor.open(
                File(filePath),
                ParcelFileDescriptor.MODE_READ_ONLY,
            ).use { fd -> PdfRenderer(fd).use(block) }

        private fun getPageCount(filePath: String): Int =
            withRenderer(filePath) { it.pageCount }

        private fun renderPages(filePath: String, scale: Float): List<ByteArray> =
            withRenderer(filePath) { renderer ->
                List(renderer.pageCount) { i ->
                    renderer.openPage(i).use { page -> renderPage(page, scale) }
                }
            }

        private fun renderPage(page: PdfRenderer.Page, scale: Float): ByteArray {
            val width = (page.width * scale).toInt()
            val height = (page.height * scale).toInt()
            val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
            try {
                bitmap.eraseColor(Color.WHITE)
                page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                val stream = ByteArrayOutputStream()
                bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)
                return stream.toByteArray()
            } finally {
                bitmap.recycle()
            }
        }
    }
}
