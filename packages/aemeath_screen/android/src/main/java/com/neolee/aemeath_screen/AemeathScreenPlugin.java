package com.neolee.aemeath_screen;

import android.content.Context;
import android.content.res.Configuration;
import android.graphics.Insets;
import android.hardware.display.DisplayManager;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.util.DisplayMetrics;
import android.view.Display;
import android.view.WindowInsets;
import android.view.WindowManager;
import android.view.WindowMetrics;

import androidx.annotation.NonNull;

import java.util.HashMap;
import java.util.Map;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.EventChannel;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * Reports the real display size, orientation and system-bar insets.
 *
 * <p>The overlay runs in a tiny square window, so Flutter's own
 * MediaQuery/View metrics inside that window say nothing about the phone
 * screen. This plugin reads WindowManager directly and streams updates when
 * the display rotates or changes size, even while the launcher activity is in
 * the background.</p>
 */
public class AemeathScreenPlugin
        implements FlutterPlugin, MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private static final String METHOD_CHANNEL = "aemeath_screen/metrics";
    private static final String EVENT_CHANNEL = "aemeath_screen/metrics_events";

    private Context context;
    private MethodChannel methodChannel;
    private EventChannel eventChannel;
    private EventChannel.EventSink eventSink;
    private DisplayManager displayManager;
    private DisplayManager.DisplayListener displayListener;
    private final Handler mainHandler = new Handler(Looper.getMainLooper());
    private final Runnable emitRunnable = this::emitMetrics;
    private Map<String, Object> lastMetrics;

    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        context = binding.getApplicationContext();
        methodChannel = new MethodChannel(binding.getBinaryMessenger(), METHOD_CHANNEL);
        methodChannel.setMethodCallHandler(this);
        eventChannel = new EventChannel(binding.getBinaryMessenger(), EVENT_CHANNEL);
        eventChannel.setStreamHandler(this);
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        if (methodChannel != null) {
            methodChannel.setMethodCallHandler(null);
            methodChannel = null;
        }
        if (eventChannel != null) {
            eventChannel.setStreamHandler(null);
            eventChannel = null;
        }
        stopListening();
        eventSink = null;
        context = null;
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        if ("getMetrics".equals(call.method)) {
            result.success(readMetrics());
        } else {
            result.notImplemented();
        }
    }

    @Override
    public void onListen(Object arguments, EventChannel.EventSink events) {
        eventSink = events;
        startListening();
        emitMetrics(true);
    }

    @Override
    public void onCancel(Object arguments) {
        eventSink = null;
        stopListening();
    }

    private void startListening() {
        if (context == null || displayManager != null) {
            return;
        }
        displayManager = (DisplayManager) context.getSystemService(Context.DISPLAY_SERVICE);
        if (displayManager == null) {
            return;
        }
        displayListener = new DisplayManager.DisplayListener() {
            @Override
            public void onDisplayAdded(int displayId) {
            }

            @Override
            public void onDisplayRemoved(int displayId) {
            }

            @Override
            public void onDisplayChanged(int displayId) {
                if (displayId == Display.DEFAULT_DISPLAY) {
                    scheduleEmit();
                }
            }
        };
        displayManager.registerDisplayListener(displayListener, mainHandler);
    }

    private void stopListening() {
        mainHandler.removeCallbacks(emitRunnable);
        if (displayManager != null && displayListener != null) {
            try {
                displayManager.unregisterDisplayListener(displayListener);
            } catch (Throwable ignored) {
            }
        }
        displayManager = null;
        displayListener = null;
    }

    private void scheduleEmit() {
        // Rotation produces several callbacks; collapse them into one update.
        mainHandler.removeCallbacks(emitRunnable);
        mainHandler.postDelayed(emitRunnable, 120);
    }

    private void emitMetrics() {
        emitMetrics(false);
    }

    private void emitMetrics(boolean force) {
        final EventChannel.EventSink sink = eventSink;
        if (sink == null) {
            return;
        }
        final Map<String, Object> metrics = readMetrics();
        if (!force && metrics.equals(lastMetrics)) {
            return;
        }
        lastMetrics = metrics;
        sink.success(metrics);
    }

    private Map<String, Object> readMetrics() {
        final Map<String, Object> result = new HashMap<>();
        final Context ctx = context;
        final WindowManager windowManager = ctx == null
                ? null
                : (WindowManager) ctx.getSystemService(Context.WINDOW_SERVICE);
        final Display display = windowManager == null ? null : windowManager.getDefaultDisplay();
        final DisplayMetrics displayMetrics = new DisplayMetrics();
        float density = ctx == null ? 1f : ctx.getResources().getDisplayMetrics().density;
        int widthPx = 0;
        int heightPx = 0;
        int rotation = 0;

        if (display != null) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.JELLY_BEAN_MR1) {
                display.getRealMetrics(displayMetrics);
            } else {
                display.getMetrics(displayMetrics);
            }
            widthPx = displayMetrics.widthPixels;
            heightPx = displayMetrics.heightPixels;
            if (displayMetrics.density > 0) {
                density = displayMetrics.density;
            }
            rotation = display.getRotation() * 90;
        }

        final double widthDp = widthPx / density;
        final double heightDp = heightPx / density;
        final boolean landscape = widthDp > heightDp;

        double left = 0;
        double top = 0;
        double right = 0;
        double bottom = 0;
        boolean haveInsets = false;

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && windowManager != null) {
            try {
                final WindowMetrics windowMetrics = windowManager.getCurrentWindowMetrics();
                final WindowInsets windowInsets = windowMetrics.getWindowInsets();
                final Insets insets = windowInsets.getInsetsIgnoringVisibility(
                        WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout());
                left = insets.left / density;
                top = insets.top / density;
                right = insets.right / density;
                bottom = insets.bottom / density;
                // An application context can report empty insets on some OEM
                // builds; treat all-zero as "unknown" and use the fallback.
                haveInsets = left + top + right + bottom > 0;
            } catch (Throwable ignored) {
                haveInsets = false;
            }
        }

        if (!haveInsets && ctx != null) {
            final float statusBar = dimensionPx(ctx, "status_bar_height") / density;
            final float navBar = dimensionPx(ctx, "navigation_bar_height") / density;
            top = statusBar;
            // The nav bar sits at the bottom in portrait and, with 3-button
            // navigation, on the side in landscape. Keeping the inset at the
            // bottom is safe on gesture navigation and merely trims a little
            // roaming space otherwise.
            bottom = navBar;
            haveInsets = statusBar + navBar > 0;
        }

        result.put("width", widthDp);
        result.put("height", heightDp);
        result.put("density", (double) density);
        result.put("left", left);
        result.put("top", top);
        result.put("right", right);
        result.put("bottom", bottom);
        result.put("orientation", landscape ? "landscape" : "portrait");
        result.put("rotation", rotation);
        result.put("hasInsets", haveInsets);
        return result;
    }

    private static int dimensionPx(Context context, String name) {
        final int id = context.getResources().getIdentifier(name, "dimen", "android");
        return id > 0 ? context.getResources().getDimensionPixelSize(id) : 0;
    }
}
