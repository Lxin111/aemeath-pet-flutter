import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:multi_window_manager/multi_window_manager.dart'
    hide screenRetriever;
import 'package:screen_retriever/screen_retriever.dart';
import 'l10n/app_localizations.dart';

import 'l10n/locale_utils.dart';
import 'models/app_settings.dart';
import 'models/pet_character.dart';
import 'platform/android_overlay_launcher.dart';
import 'platform/desktop_startup.dart';
import 'platform/desktop_window_service.dart';
import 'controllers/tray_controller.dart';
import 'services/desktop_update_notice.dart';
import 'services/update_checker.dart';
import 'services/update_prompt.dart';
import 'widgets/settings_page.dart';
import 'widgets/settings_window_app.dart';
import 'models/window_args.dart';

final SettingsController settingsController = SettingsController();
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  await settingsController.load();
  await settingsController.setupLaunchAtStartup();

  final windowId = _parseWindowId(args);
  final windowArgs = _parseWindowArgs(args, windowId);
  if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
    await initializeDesktopWindow(
      windowId: windowId,
      windowArgs: windowArgs,
      settingsController: settingsController,
    );
  }

  if (windowArgs.type == WindowArgs.typeSettings) {
    runApp(SettingsWindowApp(controller: settingsController));
  } else {
    runApp(const AemeathPetApp());
  }
}

int _parseWindowId(List<String> args) =>
    args.isEmpty ? 0 : int.tryParse(args.first) ?? 0;

WindowArgs _parseWindowArgs(List<String> args, int windowId) {
  if (windowId > 0 && args.length > 1) {
    return WindowArgs.fromJsonString(args[1]);
  }
  return WindowArgs.main;
}

class AemeathPetApp extends StatefulWidget {
  const AemeathPetApp({super.key});

  @override
  State<AemeathPetApp> createState() => _AemeathPetAppState();
}

class _AemeathPetAppState extends State<AemeathPetApp> {
  TrayController? _trayController;
  final GitHubUpdateChecker _updateChecker = GitHubUpdateChecker();

  @override
  void initState() {
    super.initState();
    if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
      _trayController = TrayController(
        controller: settingsController,
        onOpenSettings: _openSettings,
      );
      _trayController!.init();
      settingsController.addListener(_refreshTray);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkForUpdatesOnLaunch();
    });
  }

  void _refreshTray() {
    _trayController?.refresh();
  }

  @override
  void dispose() {
    settingsController.removeListener(_refreshTray);
    _trayController?.dispose();
    super.dispose();
  }

  Future<void> _checkForUpdatesOnLaunch() async {
    final result = await _updateChecker.checkForUpdates();
    if (!mounted || result == null || !result.hasUpdate) {
      return;
    }

    if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
      await _showDesktopUpdatePrompt(result);
      return;
    }

    final dialogContext = rootNavigatorKey.currentContext;
    if (dialogContext == null || !dialogContext.mounted) {
      return;
    }
    await showUpdateAvailableDialog(dialogContext, result);
  }

  Future<void> _showDesktopUpdatePrompt(UpdateCheckResult result) async {
    try {
      await DesktopUpdateNoticeStore.save(result);
      await openOrFocusSettingsWindow();
    } catch (_) {}
  }

  void _openSettings() {
    if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
      return;
    }
    final navigator = rootNavigatorKey.currentState;
    if (navigator == null) return;
    navigator.push(
      MaterialPageRoute(
        builder: (_) => SettingsPage(controller: settingsController),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppSettings>(
      valueListenable: settingsController,
      builder: (context, settings, _) {
        final locale = effectiveAppLocale(
          languageCode: settings.languageCode,
          systemLocale: WidgetsBinding.instance.platformDispatcher.locale,
        );
        final l10n = lookupAppLocalizations(locale);
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: l10n.appTitlePet,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          navigatorKey: rootNavigatorKey,
          themeMode: ThemeMode.light,
          theme: ThemeData(
            brightness: Brightness.light,
            scaffoldBackgroundColor: Colors.transparent,
            canvasColor: Colors.transparent,
          ),
          home: Platform.isAndroid
              ? AndroidOverlayLauncher(controller: settingsController)
              : PetStage(controller: settingsController),
        );
      },
    );
  }
}

class PetStage extends StatefulWidget {
  const PetStage({super.key, required this.controller});

  final SettingsController controller;

  @override
  State<PetStage> createState() => _PetStageState();
}

class _PetStageState extends State<PetStage> {
  AppSettings get settings => widget.controller.value;
  PetCharacter get character => settings.character;
  static const int _minMoveDurationMs = 60;
  final Random _random = Random();

  late String currentGif;
  int form = 0;
  Timer? idleTimer;
  int _moveGeneration = 0;
  bool isDragging = false;
  bool isMoving = false;
  bool faceLeft = false;
  Offset? screenOrigin;
  Size? screenSize;
  AppSettings? lastSettings;

  @override
  void initState() {
    super.initState();
    currentGif = character.idle1;
    _startIdleLoop();
    _initDesktopBounds();
    lastSettings = settings;
    widget.controller.addListener(_onSettingsChanged);
  }

  @override
  void dispose() {
    idleTimer?.cancel();
    _moveGeneration += 1;
    widget.controller.removeListener(_onSettingsChanged);
    super.dispose();
  }

  Future<void> _onSettingsChanged() async {
    final previous = lastSettings;
    final current = settings;
    if (previous == null) return;

    if ((Platform.isWindows || Platform.isMacOS) &&
        previous.petScale != current.petScale) {
      final size = Size(current.desktopWindowSize, current.desktopWindowSize);
      await MultiWindowManager.current.setSize(size);
      await MultiWindowManager.current.setMinimumSize(size);
      await MultiWindowManager.current.setMaximumSize(size);
    }

    if (previous.characterId != current.characterId) {
      form = 0;
      _moveGeneration += 1;
      isMoving = false;
      if (isDragging) {
        currentGif = current.character.dragAsset;
      } else {
        _startIdleLoop();
      }
    }

    if (!mounted) return;
    setState(() {});
    lastSettings = current;
  }

  Future<void> _initDesktopBounds() async {
    if (Platform.isWindows || Platform.isMacOS) {
      final display = await screenRetriever.getPrimaryDisplay();
      final size = display.visibleSize ?? display.size;
      final origin = display.visiblePosition ?? const Offset(0, 0);
      if (!mounted) return;
      setState(() {
        screenOrigin = Offset(origin.dx.toDouble(), origin.dy.toDouble());
        screenSize = Size(size.width.toDouble(), size.height.toDouble());
      });
    }

  }

  void _startIdleLoop({bool afterMove = false}) {
    idleTimer?.cancel();
    final idles = character.idlesFor(form);
    // Movement resembles idle1, so show a distinct pose on arrival.
    final first = afterMove ? 1 % idles.length : 0;
    _setGif(idles[first]);
    var shown = 1;
    idleTimer = Timer.periodic(const Duration(milliseconds: 1500), (timer) {
      if (!mounted || isDragging || isMoving) {
        timer.cancel();
        return;
      }
      if (shown == idles.length) {
        timer.cancel();
        _onMoveTap();
        return;
      }
      _setGif(idles[(first + shown) % idles.length]);
      shown++;
    });
  }

  void _setGif(String gif) {
    if (currentGif == gif) return;
    setState(() {
      currentGif = gif;
    });
  }

  void _onPanStart(DragStartDetails details) {
    _stopRoam(resetGif: false);
    isDragging = true;
    _setGif(character.asset('drag', form: form));
    if (Platform.isWindows || Platform.isMacOS) {
      MultiWindowManager.current.startDragging();
    }
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (details.delta.dx.abs() > 0.1) {
      setState(() {
        faceLeft = details.delta.dx < 0;
      });
    }
  }

  void _finishDrag() {
    isDragging = false;
    _startIdleLoop(afterMove: true);
  }

  Future<void> _onMoveTap() async {
    if (isMoving || isDragging) return;
    idleTimer?.cancel();
    isMoving = true;
    final generation = ++_moveGeneration;
    try {
      if (Platform.isWindows || Platform.isMacOS) {
        await _roamDesktop();
      }
    } finally {
      if (mounted && generation == _moveGeneration && !isDragging) {
        isMoving = false;
        _startIdleLoop(afterMove: true);
      }
    }
  }

  Future<void> _roamDesktop() async {
    if (isDragging) return;
    final origin = screenOrigin ?? Offset.zero;
    final size = screenSize ?? const Size(1280, 720);
    final windowSize = settings.desktopWindowSize;
    final availableWidth = max(0.0, size.width - windowSize);
    final availableHeight = max(0.0, size.height - windowSize);
    final next = Offset(
      origin.dx + _random.nextDouble() * availableWidth,
      origin.dy + _random.nextDouble() * availableHeight,
    );
    final generation = _moveGeneration;
    final start = await MultiWindowManager.current.getPosition();

    if (!mounted || generation != _moveGeneration) return;
    setState(() {
      currentGif = character.asset('move', form: form);
      faceLeft = next.dx < start.dx;
    });
    final arrived = await _animateTo(
      start,
      next,
      speedPxPerSec: settings.desktopRoamSpeed,
      move: MultiWindowManager.current.setPosition,
    );
    if (arrived && mounted && generation == _moveGeneration) {
      form = (form + 1) % character.forms;
    }
  }

  Future<bool> _animateTo(
    Offset start,
    Offset target, {
    required double speedPxPerSec,
    required Future<void> Function(Offset position) move,
    void Function(Offset position)? onMoved,
  }) async {
    final generation = _moveGeneration;
    final distance = (target - start).distance;
    final safeSpeed = max(1.0, speedPxPerSec);
    final durationMs =
        max(_minMoveDurationMs, (distance / safeSpeed * 1000).round());
    final duration = Duration(milliseconds: durationMs);
    const frame = Duration(milliseconds: 16);
    final steps = max(1, duration.inMilliseconds ~/ frame.inMilliseconds);

    for (var tick = 1; tick <= steps; tick += 1) {
      await Future<void>.delayed(frame);
      if (!mounted || isDragging || generation != _moveGeneration) {
        return false;
      }
      final t = tick / steps;
      final eased = Curves.easeInOut.transform(t);
      final position = Offset(
        start.dx + (target.dx - start.dx) * eased,
        start.dy + (target.dy - start.dy) * eased,
      );
      await move(position);
      if (!mounted || generation != _moveGeneration) return false;
      onMoved?.call(position);
    }
    return true;
  }

  void _stopRoam({bool resetGif = true}) {
    _moveGeneration += 1;
    idleTimer?.cancel();
    isMoving = false;
    if (resetGif && !isDragging) _startIdleLoop(afterMove: true);
  }

  @override
  Widget build(BuildContext context) {
    final petSize = settings.petSize;
    final pet = GestureDetector(
      onPanStart: _onPanStart,
      onPanUpdate: _onPanUpdate,
      onPanEnd: (_) => _finishDrag(),
      onPanCancel: _finishDrag,
      onDoubleTap: _onMoveTap,
      child: SizedBox(
        width: petSize,
        height: petSize,
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.diagonal3Values(faceLeft ? -1 : 1, 1, 1),
          child: Transform.scale(
            scale: character.visualScale,
            child: Image.asset(
              currentGif,
              fit: BoxFit.contain,
              gaplessPlayback: true,
            ),
          ),
        ),
      ),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(child: pet),
    );
  }
}
