import 'package:aemeath_pet/l10n/app_localizations.dart';
import 'package:aemeath_pet/models/app_settings.dart';
import 'package:aemeath_pet/platform/android_overlay_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('launcher sends complete ordered snapshots while pets run', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = SettingsController();
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('aemeath/pets'), (call) async {
        if (call.method == 'status') return 'stopped';
        calls.add(call);
        return null;
      },
    );
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: AndroidOverlayLauncher(controller: controller),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Overlay'));
    await tester.pumpAndSettle();
    expect(calls.single.method, 'start');
    expect(calls.single.arguments['sizeDp'], 100);
    await controller.setCharacterId('hiyuki');
    await controller.setAndroidOverlayScale(1.4);
    await controller.setMultiPet(true);
    await controller.setCharacterId('jinhsi');
    await tester.pump();
    expect(calls.last.method, 'apply');
    expect(calls.last.arguments['ids'], ['hiyuki', 'jinhsi']);
    expect(calls.last.arguments['sizeDp'], 140);
    await controller.setCharacterId('denia');
    await tester.pump();
    expect(calls.last.arguments['formCounts'], {'hiyuki': 1, 'jinhsi': 1, 'denia': 2});
    await tester.tap(find.text('Stop Overlay'));
    await tester.pumpAndSettle();
    await controller.setCharacterId('aemeath');
    expect(calls.last.method, 'stop');
  });
}
