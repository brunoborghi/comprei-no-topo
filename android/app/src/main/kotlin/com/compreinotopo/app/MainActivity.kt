package com.compreinotopo.app

import io.flutter.embedding.android.FlutterActivity

import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.compreinotopo.app/history")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "directory" -> result.success(noBackupFilesDir.absolutePath)
                    "available" -> result.success(noBackupFilesDir.usableSpace)
                    else -> result.notImplemented()
                }
            }
    }
}
