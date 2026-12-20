import 'dart:io';

import 'package:flutter/services.dart';

import 'pet_character.dart';

/// Android overrides are optional, per action and per form.
class PetLibrary {
  PetLibrary([this.root]);

  static const channel = MethodChannel('aemeath/pets');
  static const actions = ['idle1', 'idle2', 'idle3', 'idle4', 'move', 'drag'];
  String? root;

  Future<void> initialize() async {
    if (Platform.isAndroid) root = await channel.invokeMethod<String>('packRoot');
  }

  File? artwork(PetCharacter pet, int form, String action) {
    if (root == null) return null;
    final file = File('$root/${pet.id}/${form}_$action');
    return file.existsSync() ? file : null;
  }

  Future<bool> pick(PetCharacter pet, int form, String action) async {
    return await channel.invokeMethod<bool>('pickArtwork', {
      'id': pet.id, 'form': form, 'action': action,
    }) ?? false;
  }
}
