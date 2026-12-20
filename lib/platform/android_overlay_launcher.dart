import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../models/app_settings.dart';
import '../models/pet_character.dart';
import '../widgets/settings_page.dart';

enum _OverlayStatus {
  permissionNotGranted,
  running,
  stopped,
}

class AndroidOverlayLauncher extends StatefulWidget {
  const AndroidOverlayLauncher({super.key, required this.controller});

  final SettingsController controller;

  @override
  State<AndroidOverlayLauncher> createState() => _AndroidOverlayLauncherState();
}

class _AndroidOverlayLauncherState extends State<AndroidOverlayLauncher>
    with WidgetsBindingObserver {
  _OverlayStatus overlayStatus = _OverlayStatus.permissionNotGranted;
  bool overlayActive = false;
  bool hasPermission = false;
  bool _isChangingOverlay = false;
  static const _channel = MethodChannel('aemeath/pets');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.addListener(_onSettingsChanged);
    _refreshOverlayState();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onSettingsChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshOverlayState();
    }
  }

  Map<String, dynamic> _configuration() {
    final settings = widget.controller.value;
    final l10n = AppLocalizations.of(context)!;
    return {
      'ids': settings.activeIds,
      'importedForms': {
        for (final pet in PetCharacter.importSlots)
          if (settings.activeIds.contains(pet.id)) pet.id: pet.forms,
      },
      'sizeDp': settings.androidOverlaySize,
      'speed': settings.mobileRoamSpeed,
      'clickThrough': settings.clickThrough,
      'debug': settings.showOverlayDebug,
      'title': l10n.overlayNotificationTitle,
      'text': l10n.overlayNotificationContent,
    };
  }

  void _showError(PlatformException error) {
    debugPrint('Pet overlay: $error');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.overlayFailed)),
    );
  }

  Future<void> _onSettingsChanged() async {
    if (!overlayActive || _isChangingOverlay) return;
    try {
      await _channel.invokeMethod<void>('apply', _configuration());
    } on PlatformException catch (error) {
      _showError(error);
      await _refreshOverlayState();
    }
  }

  Future<void> _startOverlay() async {
    if (_isChangingOverlay) return;
    setState(() => _isChangingOverlay = true);
    try {
      if (!hasPermission) {
        await _channel.invokeMethod<void>('requestPermission');
        return;
      }
      await _channel.invokeMethod<void>('start', _configuration());
      if (!mounted) return;
      setState(() {
        overlayActive = true;
        overlayStatus = _OverlayStatus.running;
      });
    } on PlatformException catch (error) {
      _showError(error);
      await _refreshOverlayState();
    } finally {
      if (mounted) {
        setState(() => _isChangingOverlay = false);
      }
    }
  }

  Future<void> _stopOverlay() async {
    if (_isChangingOverlay) return;
    setState(() => _isChangingOverlay = true);
    try {
      await _channel.invokeMethod<void>('stop');
      overlayActive = false;
      if (mounted) {
        setState(() {
          overlayStatus = _OverlayStatus.stopped;
        });
      }
    } on PlatformException catch (error) {
      _showError(error);
    } finally {
      if (mounted) {
        setState(() => _isChangingOverlay = false);
      }
    }
  }

  Future<void> _refreshOverlayState() async {
    final state = await _channel.invokeMethod<String>('status');
    if (!mounted) return;
    final allowed = state != 'denied';
    final active = state == 'running';
    setState(() {
      hasPermission = allowed;
      overlayActive = active;
      overlayStatus = !allowed
          ? _OverlayStatus.permissionNotGranted
          : active
              ? _OverlayStatus.running
              : _OverlayStatus.stopped;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final status = switch (overlayStatus) {
      _OverlayStatus.permissionNotGranted =>
        l10n.statusOverlayPermissionNotGranted,
      _OverlayStatus.running => l10n.statusOverlayRunning,
      _OverlayStatus.stopped => l10n.statusOverlayStopped,
    };
    return Scaffold(
      backgroundColor: const Color(0xFFF5F3EF),
      appBar: AppBar(
        title: Text(l10n.appTitlePet),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _isChangingOverlay ? null : () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SettingsPage(
                    controller: widget.controller,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                status,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: hasPermission
                      ? (_isChangingOverlay
                          ? null
                          : (overlayActive ? _stopOverlay : _startOverlay))
                      : (_isChangingOverlay ? null : _startOverlay),
                  child: Text(
                    hasPermission
                        ? (overlayActive ? l10n.stopOverlay : l10n.startOverlay)
                        : l10n.requestPermission,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
