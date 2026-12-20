package com.neolee.aemeath

import android.animation.ValueAnimator
import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Point
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.GestureDetector
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewConfiguration
import android.view.WindowManager
import android.view.WindowManager.LayoutParams as Params
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.TextView
import com.bumptech.glide.Glide
import com.bumptech.glide.signature.ObjectKey
import java.io.File
import kotlin.math.hypot
import kotlin.math.roundToInt
import kotlin.random.Random

/** One small touch region, independent motion clock and rotation history per pet. */
@SuppressLint("ClickableViewAccessibility")
internal class PetWindow(
    private val context: Context, private val wm: WindowManager, private val id: String,
    private val formCount: Int
) {
    private val root = FrameLayout(context)
    private val sprite = ImageView(context)
    private val debug = TextView(context)
    private val images = Glide.with(context.applicationContext)
    private val handler = Handler(Looper.getMainLooper())
    private val params = Params().apply {
        title = "Pet:$id"
        type = if (Build.VERSION.SDK_INT >= 26) Params.TYPE_APPLICATION_OVERLAY else Params.TYPE_PHONE
        format = PixelFormat.TRANSLUCENT
        gravity = Gravity.TOP or Gravity.LEFT
        if (Build.VERSION.SDK_INT >= 30) {
            setFitInsetsTypes(0)
            layoutInDisplayCutoutMode = Params.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
        }
    }
    private val saved = mutableMapOf<Boolean, Point>()
    private var landscape = false
    private var maxX = 0
    private var maxY = 0
    private var speed = 1f
    private var attached = false
    private var dragging = false
    private var animator: ValueAnimator? = null
    private var idleIndex = 0
    private var shown = 0
    private var form = 0
    private val slop = ViewConfiguration.get(context).scaledTouchSlop
    private val taps = GestureDetector(context, object : GestureDetector.SimpleOnGestureListener() {
        override fun onDown(e: MotionEvent) = true
        override fun onDoubleTap(e: MotionEvent): Boolean {
            if (!dragging && animator == null) move()
            return true
        }
    })

    init {
        root.addView(sprite, -1, -1)
        debug.textSize = 10f
        debug.setTextColor(Color.WHITE)
        debug.setBackgroundColor(0x99000000.toInt())
        root.addView(debug, -2, -2)
        var downX = 0f
        var downY = 0f
        var originX = 0
        var originY = 0
        root.setOnTouchListener { _, e ->
            taps.onTouchEvent(e)
            when (e.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    downX = e.rawX
                    downY = e.rawY
                    originX = params.x
                    originY = params.y
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = e.rawX - downX
                    val dy = e.rawY - downY
                    if (!dragging && hypot(dx, dy) > slop) {
                        cancelMotion()
                        dragging = true
                        show("drag")
                    }
                    if (dragging) place(originX + dx.roundToInt(), originY + dy.roundToInt())
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> if (dragging) idle()
            }
            true
        }
    }

    fun configure(config: PetConfig, screen: Point, pets: Collection<PetWindow>) {
        val density = context.resources.displayMetrics.density
        val side = minOf((config.sizeDp * density).roundToInt(), screen.x, screen.y)
        val horizontal = screen.x > screen.y
        val rotated = attached && horizontal != landscape
        val resized = params.width != side || screen.x - side != maxX || screen.y - side != maxY
        val restart = resized || rotated || (dragging && config.clickThrough)
        if (rotated) saved[landscape] = Point(params.x, params.y)
        landscape = horizontal
        speed = config.speed * density
        maxX = screen.x - side
        maxY = screen.y - side
        params.width = side
        params.height = side
        params.flags = Params.FLAG_NOT_FOCUSABLE or Params.FLAG_NOT_TOUCH_MODAL or
            Params.FLAG_LAYOUT_IN_SCREEN or Params.FLAG_LAYOUT_NO_LIMITS or
            (if (config.clickThrough) Params.FLAG_NOT_TOUCHABLE else 0)
        // Android 12+ limits opacity for touch-through application overlays.
        params.alpha = if (config.clickThrough) 0.79f else 1f
        debug.visibility = if (config.debug) View.VISIBLE else View.GONE
        val position = when {
            rotated && saved.containsKey(horizontal) -> saved.getValue(horizontal)
            !attached || rotated -> spawn(pets)
            else -> Point(params.x, params.y)
        }
        place(position.x, position.y)
        if (!attached) {
            wm.addView(root, params)
            attached = true
            idle(first = 0)
        } else if (restart) {
            idle()
        }
    }

    private fun spawn(pets: Collection<PetWindow>): Point {
        val others = pets.filter { it !== this && it.attached && it.landscape == landscape }
        if (others.isEmpty()) return Point(maxX / 2, maxY / 2)
        // Prefer the free spot furthest from pets already on this display.
        return (0..24).map { Point(it % 5 * maxX / 4, it / 5 * maxY / 4) }
            .maxBy { p -> others.minOf { other ->
                hypot((p.x - other.params.x).toDouble(), (p.y - other.params.y).toDouble())
            } }
    }

    private fun place(x: Int, y: Int) {
        params.x = x.coerceIn(0, maxX)
        params.y = y.coerceIn(0, maxY)
        if (debug.visibility == View.VISIBLE) {
            debug.text = "$id ${params.width}px\n${params.x},${params.y} / $maxX,$maxY"
        }
        if (attached) wm.updateViewLayout(root, params)
    }

    private fun show(action: String) {
        val folder = if (form == 0) id else "$id/black"
        val bundled = "file:///android_asset/flutter_assets/assets/characters/$folder/$action.gif"
        val image = File(context.filesDir, "pet-packs/$id/${form}_$action")
        if (image.isFile) {
            images.load(image).signature(ObjectKey(image.lastModified()))
                .error(images.load(bundled).override(200, 200).dontTransform())
                .override(200, 200).dontTransform().into(sprite)
            return
        }
        images.asGif().load(bundled)
            .override(200, 200).dontTransform().into(sprite)
    }

    private fun cancelMotion() {
        handler.removeCallbacks(nextPose)
        animator?.cancel()
        animator = null
        dragging = false
    }

    private fun idle(first: Int = 1) {
        cancelMotion()
        idleIndex = first
        shown = 0
        nextPose.run()
    }

    private val nextPose = object : Runnable {
        override fun run() {
            if (shown == 4) {
                move()
            } else {
                show("idle${idleIndex + 1}")
                idleIndex = (idleIndex + 1) % 4
                shown++
                handler.postDelayed(this, 1500)
            }
        }
    }

    private fun move() {
        cancelMotion()
        val x = params.x
        val y = params.y
        val dx = Random.nextInt(maxX + 1) - x
        val dy = Random.nextInt(maxY + 1) - y
        sprite.scaleX = if (dx < 0) -1f else 1f
        show("move")
        val animation = ValueAnimator.ofFloat(0f, 1f)
        animator = animation
        animation.duration = (1000 * hypot(dx.toDouble(), dy.toDouble()) / speed).toLong().coerceAtLeast(80)
        animation.addUpdateListener {
            val fraction = it.animatedValue as Float
            place(x + (dx * fraction).roundToInt(), y + (dy * fraction).roundToInt())
            if (fraction >= 1f) {
                animator = null
                // A full six-action set per form. Rotation and resizing don't switch forms.
                form = (form + 1) % formCount
                idle()
            }
        }
        animation.start()
    }

    fun close() {
        cancelMotion()
        handler.removeCallbacksAndMessages(null)
        images.clear(sprite)
        if (attached) wm.removeViewImmediate(root)
        attached = false
    }
}
