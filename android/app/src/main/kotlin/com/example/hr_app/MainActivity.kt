package com.example.hr_app

import android.app.DownloadManager
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Hosts the `hr_app/files` channel used by the Downloads page.
 *
 * `file_saver` writes attachments through MediaStore on Android 10+, so the
 * saved value is a `content://` URI. `dart:io` cannot open that; this channel
 * launches ACTION_VIEW with a temporary read grant and falls back to the
 * system Downloads screen when no viewer can handle the file.
 */
class MainActivity : FlutterActivity() {
    private val channelName = "hr_app/files"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method != "open") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val uri = call.argument<String>("uri")
                val mimeType = call.argument<String>("mimeType") ?: "*/*"
                if (uri.isNullOrBlank()) {
                    result.success(false)
                    return@setMethodCallHandler
                }
                result.success(openFile(uri, mimeType))
            }
    }

    private fun openFile(location: String, mimeType: String): Boolean {
        return try {
            val uri = toUri(location)
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, mimeType)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            // No app can handle the type, or the file was deleted. The Downloads
            // folder is still a useful destination.
            openDownloadsFolder()
        }
    }

    private fun toUri(location: String): Uri {
        return if (location.startsWith("content://") || location.startsWith("file://")) {
            Uri.parse(location)
        } else {
            Uri.fromFile(File(location))
        }
    }

    private fun openDownloadsFolder(): Boolean {
        return try {
            startActivity(Intent(DownloadManager.ACTION_VIEW_DOWNLOADS))
            true
        } catch (_: Exception) {
            false
        }
    }
}
