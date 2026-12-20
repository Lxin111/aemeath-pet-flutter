import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aemeath_pet/models/pet_library.dart';
import 'package:aemeath_pet/models/pet_character.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('each selectable form has six distinct packaged GIF paths', () async {
    final paths = <String>{};
    for (final pet in PetCharacter.builtIn) {
      for (var form = 0; form < pet.forms; form++) {
        for (final action in PetLibrary.actions) {
          final path = pet.asset(action, form: form);
          expect(paths.add(path), isTrue, reason: path);
          final data = await rootBundle.load(path);
          expect(data.getUint8(0), 0x47, reason: path);
        }
      }
    }
    expect(paths, hasLength(78));
  });
  group('PetCharacter', () {
    test('builds asset paths for the bundled character', () {
      const character = PetCharacter.aemeath;

      expect(character.idleGifs, <String>[
        'assets/characters/aemeath/idle1.gif',
        'assets/characters/aemeath/idle2.gif',
        'assets/characters/aemeath/idle3.gif',
        'assets/characters/aemeath/idle4.gif',
      ]);
      expect(
        character.moveAsset,
        'assets/characters/aemeath/move.gif',
      );
      expect(
        character.dragAsset,
        'assets/characters/aemeath/drag.gif',
      );
      expect(character.nameFor('zh'), '飞行雪绒');
      expect(character.nameFor('en'), 'Aemeath');
    });

    test('builds asset paths for Jinhsi', () {
      const character = PetCharacter.jinhsi;

      expect(character.idleGifs, <String>[
        'assets/characters/jinhsi/idle1.gif',
        'assets/characters/jinhsi/idle2.gif',
        'assets/characters/jinhsi/idle3.gif',
        'assets/characters/jinhsi/idle4.gif',
      ]);
      expect(character.moveAsset, 'assets/characters/jinhsi/move.gif');
      expect(character.dragAsset, 'assets/characters/jinhsi/drag.gif');
      expect(character.nameFor('zh'), '今汐');
      expect(character.nameFor('en'), 'Jinhsi');
    });

    test('registers Shorekeeper, Hiyuki and Phrolova', () {
      const expected = <String, (String, String, String)>{
        'shorekeeper': ('Shorekeeper', '守岸人', 'shorekeeper'),
        'hiyuki': ('Hiyuki', '绯雪', 'hiyuki'),
        'phrolova': ('Phrolova', '弗洛洛', 'phrolova'),
      };

      for (final entry in expected.entries) {
        final character = PetCharacter.byId(entry.key);
        final (nameEn, nameZh, assetDir) = entry.value;

        expect(character.id, entry.key);
        expect(character.nameEn, nameEn);
        expect(character.nameZh, nameZh);
        expect(character.nameFor('zh'), nameZh);
        expect(character.nameFor('en'), nameEn);
        expect(character.idleCount, 4);
        expect(character.idleGifs.first,
            'assets/characters/$assetDir/idle1.gif');
        expect(character.idleGifs.last,
            'assets/characters/$assetDir/idle4.gif');
        expect(character.moveAsset, 'assets/characters/$assetDir/move.gif');
        expect(character.dragAsset, 'assets/characters/$assetDir/drag.gif');
        expect(PetCharacter.isKnown(entry.key), isTrue);
      }

      expect(
        PetCharacter.builtIn.map((character) => character.id).toList(),
        <String>[
          'aemeath',
          'jinhsi',
          'shorekeeper',
          'hiyuki',
          'phrolova',
          'chisa',
          'phoebe',
          'denia',
          'lily',
          'iuno',
          'mornye',
          'cartethyia',
        ],
      );
    });

    test('falls back to idle when an action is missing', () {
      const character = PetCharacter(
        id: 'idle_only',
        nameEn: 'Idle Only',
        nameZh: '仅待机',
        assetDirectory: 'assets/characters/idle_only',
        idleCount: 1,
        hasMove: false,
        hasDrag: false,
      );

      expect(character.idleGifs, <String>[
        'assets/characters/idle_only/idle1.gif',
      ]);
      expect(character.moveAsset, character.idle1);
      expect(character.dragAsset, character.idle1);
    });

    test('resolves known ids and defaults unknown ones', () {
      expect(PetCharacter.byId('aemeath'), PetCharacter.aemeath);
      expect(PetCharacter.byId('jinhsi'), PetCharacter.jinhsi);
      expect(PetCharacter.byId('shorekeeper'), PetCharacter.shorekeeper);
      expect(PetCharacter.byId('hiyuki'), PetCharacter.hiyuki);
      expect(PetCharacter.byId('phrolova'), PetCharacter.phrolova);
      expect(PetCharacter.byId('unknown'), PetCharacter.aemeath);
      expect(PetCharacter.byId(null), PetCharacter.aemeath);
      expect(PetCharacter.isKnown('aemeath'), isTrue);
      expect(PetCharacter.isKnown('jinhsi'), isTrue);
      expect(PetCharacter.isKnown('shorekeeper'), isTrue);
      expect(PetCharacter.isKnown('hiyuki'), isTrue);
      expect(PetCharacter.isKnown('phrolova'), isTrue);
      expect(PetCharacter.isKnown('unknown'), isFalse);
    });
  });
}
