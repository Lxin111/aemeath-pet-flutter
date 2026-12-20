package com.neolee.aemeath

import android.content.Intent
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val packRoot get() = File(filesDir, "pet-packs")
    private var picking: Pair<File, MethodChannel.Result>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aemeath/pets")
            .setMethodCallHandler { call, result ->
                val service = Intent(this, PetService::class.java)
                try {
                    when (call.method) {
                        "packRoot" -> result.success(packRoot.absolutePath)
                        "pickArtwork" -> {
                            check(picking == null)
                            val id = requireNotNull(call.argument<String>("id"))
                            val form = requireNotNull(call.argument<Int>("form"))
                            val action = requireNotNull(call.argument<String>("action"))
                            require(id.matches(Regex("[a-z0-9_]+")) && form in 0..1)
                            require(action.matches(Regex("idle[1-4]|move|drag")))
                            val select = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = "image/*"
                                putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("image/gif", "image/png", "image/webp"))
                            }
                            startActivityForResult(select, 7124)
                            picking = File(packRoot, "$id/${form}_$action") to result
                        }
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

    @Deprecated("FlutterActivity forwards activity results through this callback")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != 7124) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val (target, reply) = picking ?: return
        picking = null
        val uri = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            reply.success(false)
            return
        }
        Thread {
            val temp = File(target.path + ".tmp")
            try {
                target.parentFile!!.mkdirs()
                requireNotNull(contentResolver.openInputStream(uri)).use { input ->
                    temp.outputStream().use { output ->
                        val buffer = ByteArray(32768)
                        var total = 0
                        while (true) {
                            val n = input.read(buffer)
                            if (n < 0) break
                            total += n
                            require(total <= 8 * 1024 * 1024)
                            output.write(buffer, 0, n)
                        }
                    }
                }
                val opts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                BitmapFactory.decodeFile(temp.path, opts)
                require(opts.outWidth in 1..2048 && opts.outHeight in 1..2048)
                require(opts.outMimeType in setOf("image/gif", "image/png", "image/webp"))
                requireNotNull(BitmapFactory.decodeFile(temp.path)).recycle()
                check(temp.renameTo(target))
                runOnUiThread { reply.success(true) }
            } catch (e: Exception) {
                temp.delete()
                runOnUiThread { reply.error("artwork", e.message, null) }
            }
        }.start()
    }
}
