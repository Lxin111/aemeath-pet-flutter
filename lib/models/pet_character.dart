import 'package:flutter/foundation.dart';

/// A bundled pack with optional user-provided overrides on Android.
///
/// A pack lives in `assets/characters/<id>/` and contains:
/// `idle1.gif` ... `idleN.gif`, and optionally `move.gif` and `drag.gif`.
/// Missing optional actions fall back to the first idle frame.
@immutable
class PetCharacter {
  const PetCharacter({
    required this.id,
    required this.nameEn,
    required this.nameZh,
    required this.assetDirectory,
    this.forms = 1,
    this.idleCount = 4,
    this.hasMove = true,
    this.hasDrag = true,
    this.visualScale = 1.0,
  }) : assert(idleCount > 0), assert(forms == 1 || forms == 2);

  static const String defaultId = 'aemeath';

  final String id;
  final String nameEn;
  final String nameZh;
  final String assetDirectory;
  final int forms;
  final int idleCount;
  final bool hasMove;
  final bool hasDrag;

  /// Per-character visual tweak for packs whose artwork is drawn at a
  /// different size than the default 200x200 canvas.
  final double visualScale;

  String nameFor(String languageCode) =>
      languageCode.toLowerCase().startsWith('zh') ? nameZh : nameEn;

  String asset(String action, {int form = 0}) {
    assert(form >= 0 && form < forms);
    final directory = form == 0 ? assetDirectory : '$assetDirectory/black';
    if ((action == 'move' && !hasMove) || (action == 'drag' && !hasDrag)) {
      action = 'idle1';
    }
    return '$directory/$action.gif';
  }

  String get idle1 => asset('idle1');

  String get moveAsset => asset('move');

  String get dragAsset => asset('drag');

  List<String> get idleGifs => idlesFor(0);

  List<String> idlesFor(int form) => List<String>.generate(
        idleCount,
        (index) => asset('idle${index + 1}', form: form),
        growable: false,
      );

  static const PetCharacter aemeath = PetCharacter(
    id: defaultId,
    nameEn: 'Aemeath',
    nameZh: '飞行雪绒',
    assetDirectory: 'assets/characters/aemeath',
  );

  static const PetCharacter jinhsi = PetCharacter(
    id: 'jinhsi',
    nameEn: 'Jinhsi',
    nameZh: '今汐',
    assetDirectory: 'assets/characters/jinhsi',
  );

  static const PetCharacter shorekeeper = PetCharacter(
    id: 'shorekeeper',
    nameEn: 'Shorekeeper',
    nameZh: '守岸人',
    assetDirectory: 'assets/characters/shorekeeper',
  );

  static const PetCharacter hiyuki = PetCharacter(
    id: 'hiyuki',
    nameEn: 'Hiyuki',
    nameZh: '绯雪',
    assetDirectory: 'assets/characters/hiyuki',
  );

  static const PetCharacter phrolova = PetCharacter(
    id: 'phrolova',
    nameEn: 'Phrolova',
    nameZh: '弗洛洛',
    assetDirectory: 'assets/characters/phrolova',
  );

  /// Register new built-in characters here.
  static const List<PetCharacter> builtIn = <PetCharacter>[
    aemeath,
    jinhsi,
    shorekeeper,
    hiyuki,
    phrolova,
    PetCharacter(id: 'chisa', nameEn: 'Chisa', nameZh: '千咲',
        assetDirectory: 'assets/characters/chisa'),
    PetCharacter(id: 'phoebe', nameEn: 'Phoebe', nameZh: '菲比',
        assetDirectory: 'assets/characters/phoebe'),
    PetCharacter(id: 'denia', nameEn: 'Denia', nameZh: '达妮娅', forms: 2,
        assetDirectory: 'assets/characters/denia'),
    PetCharacter(id: 'lily', nameEn: 'Lily', nameZh: '莉莉',
        assetDirectory: 'assets/characters/lily'),
    PetCharacter(id: 'iuno', nameEn: 'Iuno', nameZh: '尤诺',
        assetDirectory: 'assets/characters/iuno'),
    PetCharacter(id: 'mornye', nameEn: 'Mornye', nameZh: '莫宁',
        assetDirectory: 'assets/characters/mornye'),
    PetCharacter(id: 'cartethyia', nameEn: 'Cartethyia', nameZh: '卡提希娅',
        assetDirectory: 'assets/characters/cartethyia'),
  ];

  static bool isKnown(String? id) =>
      builtIn.any((character) => character.id == id);

  static PetCharacter byId(String? id) => builtIn.firstWhere(
        (character) => character.id == id,
        orElse: () => aemeath,
      );
}
