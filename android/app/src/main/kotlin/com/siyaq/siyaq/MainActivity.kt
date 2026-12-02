package com.siyaq.siyaq

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        private const val OTA_CLEANUP_CHANNEL = "com.siyaq.siyaq/ota_cleanup"
    }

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
