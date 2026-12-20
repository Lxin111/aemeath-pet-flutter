import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:aemeath_pet/models/app_settings.dart';
import 'package:aemeath_pet/models/pet_character.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a removed pet falls back only when no other selection remains', () async {
    for (final pets in [<String>['lily'], <String>['lily', 'denia', 'chisa']]) {
      SharedPreferences.setMockInitialValues({
        'activePetIds': pets,
        'characterId': 'lily',
        'multiPet': pets.length > 1,
      });
      final controller = SettingsController();
      await controller.load();
      expect(controller.value.activeIds,
          pets.length == 1 ? ['aemeath'] : ['denia', 'chisa']);
      controller.dispose();
    }
  });

  test('restores bundled pets even with incomplete legacy overrides', () async {
    final folder = Directory.systemTemp.createTempSync('pet-import-');
    addTearDown(() => folder.deleteSync(recursive: true));
    SharedPreferences.setMockInitialValues({
      'activePetIds': <String>['denia', 'chisa', 'unknown', 'hiyuki'],
      'multiPet': true,
    });
    final controller = SettingsController();
    controller.library.root = folder.path;
    for (final id in ['chisa', 'denia']) {
      File('${folder.path}/$id/0_idle1').createSync(recursive: true);
    }
    await controller.load();
    expect(controller.value.activeIds, ['denia', 'chisa', 'hiyuki']);
    final pet = controller.value.character;
    expect(controller.library.artwork(pet, 0, 'idle1'), isNotNull);
    expect(controller.library.artwork(pet, 1, 'idle1'), isNull);
    expect(pet.asset('idle1', form: 1), 'assets/characters/denia/black/idle1.gif');
    await controller.setCharacterId('denia');
    expect(controller.value.activeIds, ['chisa', 'hiyuki']);
  });

  test('migrates a tiny overlay and persists single and multiple selections', () async {
    SharedPreferences.setMockInitialValues({
      'androidOverlayScale': 0.1,
      'characterId': 'hiyuki',
    });
    final controller = SettingsController();
    await controller.load();
    expect(controller.value.androidOverlaySize, 100);
    expect(controller.value.activeIds, ['hiyuki']);
    await controller.setCharacterId('jinhsi');
    expect(controller.value.activeIds, ['jinhsi']);
    await controller.setMultiPet(true);
    for (final id in ['shorekeeper', 'phrolova', 'hiyuki', 'aemeath']) {
      await controller.setCharacterId(id);
    }
    await controller.setAndroidOverlayScale(1.6);
    final restored = SettingsController();
    await restored.load();
    expect(restored.value.androidOverlaySize, 160);
    expect(restored.value.activeIds, ['jinhsi', 'shorekeeper', 'phrolova', 'hiyuki', 'aemeath']);
    await restored.setMultiPet(false);
    expect(restored.value.activeIds, ['jinhsi']);
    await restored.setMultiPet(true);
    for (final id in restored.value.activeIds) {
      await restored.setCharacterId(id);
    }
    expect(restored.value.activeIds, ['aemeath']);
  });

  group('AppSettings', () {
    test('round-trips through a map', () {
      const settings = AppSettings(
        petScale: 1.25,
        desktopRoamSpeed: 140,
        mobileRoamSpeed: 210,
        androidOverlayScale: 1.5,
        showOverlayDebug: true,
        clickThrough: true,
        launchAtStartup: true,
        languageCode: 'zh',
        characterId: 'aemeath',
      );

      expect(AppSettings.fromMap(settings.toMap()), settings);
      expect(settings.hashCode, AppSettings.fromMap(settings.toMap()).hashCode);
    });

    test('uses the supplied fallback for missing or invalid values', () {
      const fallback = AppSettings(
        petScale: 1.1,
        desktopRoamSpeed: 130,
        mobileRoamSpeed: 190,
        androidOverlayScale: 0.9,
        showOverlayDebug: true,
        clickThrough: false,
        launchAtStartup: true,
        languageCode: 'en',
      );

      final settings = AppSettings.fromMap(
        <String, dynamic>{
          'petScale': 2,
          'clickThrough': true,
          'mobileRoamSpeed': 'fast',
          'androidOverlayScale': -1,
          'showOverlayDebug': 1,
          'languageCode': 'unsupported',
        },
        fallback: fallback,
      );

      expect(settings.petScale, 2);
      expect(settings.clickThrough, isTrue);
      expect(settings.desktopRoamSpeed, fallback.desktopRoamSpeed);
      expect(settings.mobileRoamSpeed, fallback.mobileRoamSpeed);
      expect(settings.androidOverlayScale, fallback.androidOverlayScale);
      expect(settings.showOverlayDebug, fallback.showOverlayDebug);
      expect(settings.languageCode, fallback.languageCode);
    });

    test('copyWith preserves unchanged fields', () {
      final updated = AppSettings.defaults.copyWith(petScale: 1.75);

      expect(updated.petScale, 1.75);
      expect(updated.desktopRoamSpeed, AppSettings.defaults.desktopRoamSpeed);
      expect(updated.languageCode, AppSettings.defaults.languageCode);
      expect(updated.characterId, AppSettings.defaults.characterId);
    });

    test('resolves a registered non-default character', () {
      final settings = AppSettings.defaults.copyWith(characterId: 'jinhsi');

      expect(settings.character.id, 'jinhsi');
      expect(settings.character.nameZh, '今汐');
      expect(settings.toMap()['characterId'], 'jinhsi');
    });

    test('falls back to the default character for unknown ids', () {
      final settings = AppSettings.fromMap(
        <String, dynamic>{'characterId': 'unknown'},
      );

      expect(settings.characterId, PetCharacter.defaultId);
      expect(settings.character.id, PetCharacter.defaultId);
    });
  });
}
