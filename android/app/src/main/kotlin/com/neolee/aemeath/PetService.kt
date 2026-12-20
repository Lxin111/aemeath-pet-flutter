package com.neolee.aemeath

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Point
import android.hardware.display.DisplayManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.Display
import android.view.WindowManager
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

internal data class PetConfig(
    val importedForms: Map<String, Int>,
    val ids: List<String>, val sizeDp: Float, val speed: Float,
    val clickThrough: Boolean, val debug: Boolean, val title: String, val text: String
) {
    companion object {
        fun from(call: MethodCall): PetConfig {
            val ids = requireNotNull(call.argument<List<String>>("ids")).distinct()
            require(ids.isNotEmpty() && ids.all { it.matches(Regex("[a-z0-9_]+")) })
            return PetConfig(
                call.argument<Map<String, Int>>("importedForms") ?: emptyMap(),
                ids, requireNotNull(call.argument<Number>("sizeDp")).toFloat().coerceIn(50f, 200f),
                requireNotNull(call.argument<Number>("speed")).toFloat().coerceIn(10f, 320f),
                call.argument<Boolean>("clickThrough") == true, call.argument<Boolean>("debug") == true,
                requireNotNull(call.argument<String>("title")), requireNotNull(call.argument<String>("text"))
            )
        }
    }
}

// Activity and service share the main thread. Acknowledge startup only once
// WindowManager has accepted the initial windows, never on a fixed delay.
class PetService : Service(), DisplayManager.DisplayListener {
    companion object {
        private var active: PetService? = null
        private var pending: Pair<PetConfig, MethodChannel.Result>? = null
        val running get() = active != null

        internal fun start(config: PetConfig, result: MethodChannel.Result, launch: () -> Unit) {
            check(pending == null)
            pending = config to result
            try {
                launch()
            } catch (e: Exception) {
                pending = null
                throw e
            }
        }

        internal fun update(config: PetConfig) = checkNotNull(active).applyConfig(config)
    }

    private val windows = mutableMapOf<String, PetWindow>()
    private val handler = Handler(Looper.getMainLooper())
    private val displays by lazy { getSystemService(DISPLAY_SERVICE) as DisplayManager }
    private val wm by lazy { getSystemService(WINDOW_SERVICE) as WindowManager }
    private lateinit var config: PetConfig

    override fun onBind(intent: Intent?) = null

    override fun onCreate() {
        super.onCreate()
        displays.registerDisplayListener(this, handler)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val request = pending ?: return START_NOT_STICKY
        pending = null
        val (initial, reply) = request
        try {
            val channel = "pet_windows"
            val builder = if (Build.VERSION.SDK_INT >= 26) {
                val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
                nm.createNotificationChannel(NotificationChannel(channel, initial.title, NotificationManager.IMPORTANCE_LOW))
                Notification.Builder(this, channel)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(this)
            }
            val open = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            startForeground(17, builder.setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(initial.title).setContentText(initial.text)
                .setContentIntent(open).setOngoing(true).build())
            applyConfig(initial)
            active = this
            reply.success(null)
        } catch (e: Exception) {
            stopSelf()
            reply.error("start", e.message, null)
        }
        return START_NOT_STICKY
    }

    private fun applyConfig(next: PetConfig) {
        val screen = Point()
        @Suppress("DEPRECATION")
        wm.defaultDisplay.getRealSize(screen)
        if (screen.x <= 0 || screen.y <= 0) return
        val added = mutableMapOf<String, PetWindow>()
        try {
            next.ids.forEach { id ->
                val pet = windows[id] ?: PetWindow(this, wm, id, next.importedForms[id])
                    .also { added[id] = it }
                pet.configure(next, screen, windows.values + added.values)
            }
        } catch (e: Exception) {
            added.values.forEach { it.close() }
            throw e
        }
        for (id in windows.keys - next.ids.toSet()) windows.remove(id)?.close()
        windows.putAll(added)
        config = next
    }

    private val refresh = Runnable {
        if (active === this) {
            try {
                applyConfig(config)
            } catch (e: RuntimeException) {
                android.util.Log.e("PetService", "Cannot relayout pets", e)
                stopSelf()
            }
        }
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        onDisplayChanged(Display.DEFAULT_DISPLAY)
    }

    override fun onDisplayChanged(displayId: Int) {
        if (displayId != Display.DEFAULT_DISPLAY) return
        handler.removeCallbacks(refresh)
        handler.postDelayed(refresh, 80)
    }
    override fun onDisplayAdded(displayId: Int) = Unit
    override fun onDisplayRemoved(displayId: Int) = Unit

    override fun onDestroy() {
        if (active === this) active = null
        handler.removeCallbacks(refresh)
        displays.unregisterDisplayListener(this)
        windows.values.forEach { it.close() }
        windows.clear()
        super.onDestroy()
    }
}
