package com.neolee.aemeath

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aemeath/pets")
            .setMethodCallHandler { call, result ->
                val service = Intent(this, PetService::class.java)
                try {
                    when (call.method) {
                        "status" -> result.success(when {
                            !Settings.canDrawOverlays(this) -> "denied"
                            PetService.running -> "running"
                            else -> "stopped"
                        })
                        "requestPermission" -> {
                            startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName")))
                            result.success(null)
                        }
                        "start", "apply" -> {
                            check(Settings.canDrawOverlays(this)) { "Overlay permission missing" }
                            val config = PetConfig.from(call)
                            if (call.method == "apply") {
                                PetService.update(config)
                                result.success(null)
                            } else {
                                PetService.start(config, result) {
                                    if (Build.VERSION.SDK_INT >= 26) startForegroundService(service)
                                    else startService(service)
                                }
                            }
                        }
                        "stop" -> {
                            stopService(service)
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("overlay", e.message, null)
                }
            }
    }
}
