package com.siyaq.siyaq

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import android.database.Cursor
import android.media.Ringtone
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        private const val OTA_CLEANUP_CHANNEL = "com.siyaq.siyaq/ota_cleanup"
        private const val NATIVE_BRIDGE_CHANNEL = "com.siyaq.siyaq/meeqaf_native"
        private const val REQ_PICK_RINGTONE = 4101
        private const val REQ_PICK_AUDIO_FILE = 4102
    }

    private var pendingSoundResult: MethodChannel.Result? = null
    private var activePreviewRingtone: Ringtone? = null
    private val previewHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, OTA_CLEANUP_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "cleanupOldApks") {
                    result.success(cleanupOtaApks())
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NATIVE_BRIDGE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickSystemSound" -> {
                        val currentUriStr = call.argument<String>("currentUri")
                        launchSystemSoundPicker(currentUriStr, result)
                    }
                    "pickAudioFile" -> {
                        launchDeviceAudioPicker(result)
                    }
                    "previewSound" -> {
                        val uriStr = call.argument<String>("uri")
                        previewNotificationSound(uriStr)
                        result.success(true)
                    }
                    "previewRawSound" -> {
                        val rawName = call.argument<String>("rawName") ?: ""
                        if (rawName.isNotEmpty()) {
                            val resUri = "android.resource://${applicationContext.packageName}/raw/$rawName"
                            previewNotificationSound(resUri)
                        }
                        result.success(true)
                    }
                    "refreshHomeWidgets" -> {
                        MeeqafWidgetHelper.updateAllWidgets(applicationContext)
                        result.success(true)
                    }
                    "requestPinWidget" -> {
                        val widgetType = call.argument<String>("widgetType") ?: "tasks"
                        result.success(requestPinWidget(widgetType))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun launchSystemSoundPicker(currentUriStr: String?, result: MethodChannel.Result) {
        pendingSoundResult?.success(null)
        pendingSoundResult = result
        try {
            val intent = Intent(RingtoneManager.ACTION_RINGTONE_PICKER).apply {
                putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_NOTIFICATION)
                putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT, true)
                putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_SILENT, false)
                val existing = if (!currentUriStr.isNullOrEmpty()) Uri.parse(currentUriStr)
                else RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                putExtra(RingtoneManager.EXTRA_RINGTONE_EXISTING_URI, existing)
            }
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQ_PICK_RINGTONE)
        } catch (e: Exception) {
            pendingSoundResult = null
            result.error("RINGTONE_PICKER_ERROR", e.message, null)
        }
    }

    private fun launchDeviceAudioPicker(result: MethodChannel.Result) {
        pendingSoundResult?.success(null)
        pendingSoundResult = result
        try {
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "audio/*"
                addFlags(
                    Intent.FLAG_GRANT_READ_URI_PERMISSION or
                        Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION
                )
            }
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQ_PICK_AUDIO_FILE)
        } catch (e: Exception) {
            pendingSoundResult = null
            result.error("AUDIO_PICKER_ERROR", e.message, null)
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_PICK_RINGTONE) {
            val callback = pendingSoundResult
            pendingSoundResult = null
            if (callback == null) return
            if (resultCode != Activity.RESULT_OK || data == null) {
                callback.success(null)
                return
            }
            val uri: Uri? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                data.getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI, Uri::class.java)
            } else {
                data.getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
            }
            if (uri == null) {
                callback.success(null)
                return
            }
            val title = try {
                RingtoneManager.getRingtone(this, uri)?.getTitle(this) ?: "نغمة النظام"
            } catch (_: Exception) {
                "نغمة النظام"
            }
            callback.success(mapOf("uri" to uri.toString(), "name" to title))
        } else if (requestCode == REQ_PICK_AUDIO_FILE) {
            val callback = pendingSoundResult
            pendingSoundResult = null
            if (callback == null) return
            if (resultCode != Activity.RESULT_OK || data?.data == null) {
                callback.success(null)
                return
            }
            val uri = data.data!!
            try {
                contentResolver.takePersistableUriPermission(
                    uri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION
                )
            } catch (_: Exception) {}
            val displayName = resolveDisplayName(uri) ?: "صوت من الجهاز"
            callback.success(mapOf("uri" to uri.toString(), "name" to displayName))
        }
    }

    private fun resolveDisplayName(uri: Uri): String? {
        var cursor: Cursor? = null
        return try {
            cursor = contentResolver.query(uri, null, null, null, null)
            if (cursor != null && cursor.moveToFirst()) {
                val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (idx >= 0) cursor.getString(idx) else null
            } else null
        } catch (_: Exception) {
            null
        } finally {
            cursor?.close()
        }
    }

    private fun previewNotificationSound(uriStr: String?) {
        try {
            activePreviewRingtone?.stop()
            val uri = if (!uriStr.isNullOrEmpty()) Uri.parse(uriStr)
            else RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            val ringtone = RingtoneManager.getRingtone(applicationContext, uri)
            activePreviewRingtone = ringtone
            ringtone?.play()
            previewHandler.removeCallbacksAndMessages(null)
            previewHandler.postDelayed({
                try {
                    ringtone?.stop()
                } catch (_: Exception) {}
            }, 3000L)
        } catch (_: Exception) {}
    }

    private fun requestPinWidget(widgetType: String): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val appWidgetManager = AppWidgetManager.getInstance(this)
        if (!appWidgetManager.isRequestPinAppWidgetSupported) return false
        val providerClass = when (widgetType) {
            "compact" -> MeeqafCompactWidgetProvider::class.java
            "prayers" -> MeeqafPrayersWidgetProvider::class.java
            "progress" -> MeeqafProgressWidgetProvider::class.java
            "agenda" -> MeeqafAgendaWidgetProvider::class.java
            else -> MeeqafTasksWidgetProvider::class.java
        }
        val provider = ComponentName(this, providerClass)
        return appWidgetManager.requestPinAppWidget(provider, null, null)
    }

    private fun cleanupOtaApks(): Long {
        var deletedBytes = 0L
        try {
            val otaDir = File(applicationInfo.dataDir, "files/ota_update")
            if (otaDir.exists() && otaDir.isDirectory) {
                otaDir.listFiles()?.forEach { file ->
                    if (file.isFile && file.name.endsWith(".apk", ignoreCase = true)) {
                        val size = file.length()
                        if (file.delete()) {
                            deletedBytes += size
                        }
                    }
                }
            }
        } catch (_: Exception) {
            // تجاهل أي خطأ عرضي أثناء التنظيف حتى لا يؤثر على إقلاع التطبيق
        }
        return deletedBytes
    }
}
