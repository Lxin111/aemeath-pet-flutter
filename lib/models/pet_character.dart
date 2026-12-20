import 'package:flutter/foundation.dart';

/// A built-in character pack.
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
    this.idleCount = 4,
    this.hasMove = true,
    this.hasDrag = true,
    this.visualScale = 1.0,
  }) : assert(idleCount > 0);

  static const String defaultId = 'aemeath';

  final String id;
  final String nameEn;
  final String nameZh;
  final String assetDirectory;
  final int idleCount;
  final bool hasMove;
  final bool hasDrag;

  /// Per-character visual tweak for packs whose artwork is drawn at a
  /// different size than the default 200x200 canvas.
  final double visualScale;

  String nameFor(String languageCode) =>
      languageCode.toLowerCase().startsWith('zh') ? nameZh : nameEn;

  String get idle1 => '$assetDirectory/idle1.gif';

  String get moveAsset =>
      hasMove ? '$assetDirectory/move.gif' : idle1;

  String get dragAsset =>
      hasDrag ? '$assetDirectory/drag.gif' : idle1;

  List<String> get idleGifs => List<String>.generate(
        idleCount,
        (index) => '$assetDirectory/idle${index + 1}.gif',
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
  ];

  static bool isKnown(String? id) =>
      builtIn.any((character) => character.id == id);

  static PetCharacter byId(String? id) => builtIn.firstWhere(
        (character) => character.id == id,
        orElse: () => aemeath,
      );
}
