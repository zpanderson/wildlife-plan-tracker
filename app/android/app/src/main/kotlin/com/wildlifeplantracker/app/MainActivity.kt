package com.wildlifeplantracker.app

import android.os.StatFs
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // S03-26: the free space a restore needs, read by ChannelDiskSpace
        // (lib/core/platform/disk_space.dart).
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.wildlifeplantracker.app/disk_space",
        ).setMethodCallHandler { call, result ->
            if (call.method != "freeBytes") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val path = call.argument<String>("path")
            if (path == null) {
                result.error("no_path", "path is missing", null)
                return@setMethodCallHandler
            }
            try {
                result.success(StatFs(path).availableBytes)
            } catch (e: IllegalArgumentException) {
                result.error("statfs", e.message, null)
            }
        }
    }
}
