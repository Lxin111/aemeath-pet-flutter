library aemeath_screen;

import 'package:flutter/services.dart';

/// Display metrics reported by the Android host.
///
/// All values are in logical pixels (dp), matching the coordinate space used
/// by `FlutterOverlayWindow.moveOverlay` / `getOverlayPosition`.
class AemeathScreenMetrics {
  const AemeathScreenMetrics({
    required this.width,
    required this.height,
    required this.density,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
    required this.orientation,
    required this.rotation,
  });

  final double width;
  final double height;
  final double density;
  final double left;
  final double top;
  final double right;
  final double bottom;

  /// `portrait` or `landscape`.
  final String orientation;

  /// Display rotation in degrees: 0, 90, 180 or 270.
  final int rotation;

  bool get isLandscape => orientation == 'landscape';
  bool get isPortrait => !isLandscape;

  factory AemeathScreenMetrics.fromMap(Map<dynamic, dynamic> map) {
    double value(String key, [double fallback = 0]) {
      final raw = map[key];
      return raw is num && raw.isFinite ? raw.toDouble() : fallback;
    }

    final width = value('width');
    final height = value('height');
    final rotation = (map['rotation'] as num?)?.toInt() ?? 0;
    final reported = map['orientation'];
    final orientation = reported is String && reported.isNotEmpty
        ? reported
        : (width > height ? 'landscape' : 'portrait');
    return AemeathScreenMetrics(
      width: width,
      height: height,
      density: value('density', 1),
      left: value('left'),
      top: value('top'),
      right: value('right'),
      bottom: value('bottom'),
      orientation: orientation,
      rotation: rotation,
    );
  }

  @override
  String toString() =>
      'AemeathScreenMetrics(${width}x$height, $orientation, rotation=$rotation, '
      'insets=$left/$top/$right/$bottom)';
}

class AemeathScreen {
  const AemeathScreen._();

  static const MethodChannel _methods =
      MethodChannel('aemeath_screen/metrics');
  static const EventChannel _events =
      EventChannel('aemeath_screen/metrics_events');

  /// One-shot display metrics read.
  static Future<AemeathScreenMetrics> getMetrics() async {
    final map = await _methods.invokeMethod<Map<dynamic, dynamic>>('getMetrics');
    return AemeathScreenMetrics.fromMap(map ?? const {});
  }

  /// Emits a new value whenever the display rotates, changes size or changes
  /// its insets. The stream is backed by DisplayManager on the Android side,
  /// so it keeps working while the launcher activity is in the background.
  static Stream<AemeathScreenMetrics> get onMetricsChanged => _events
      .receiveBroadcastStream()
      .map((event) => AemeathScreenMetrics.fromMap(event as Map<dynamic, dynamic>));
}
