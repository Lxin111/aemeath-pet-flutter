import 'package:flutter/material.dart';

import '../models/pet_character.dart';
import '../models/pet_library.dart';

class CharacterPicker extends StatelessWidget {
  const CharacterPicker({
    super.key,
    required this.characters,
    required this.selectedIds,
    required this.languageCode,
    required this.onSelected,
    required this.library,
    required this.onImport,
  });

  final List<PetCharacter> characters;
  final List<String> selectedIds;
  final String languageCode;
  final ValueChanged<String> onSelected;
  final PetLibrary library;
  final ValueChanged<PetCharacter> onImport;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final character in characters)
          _CharacterTile(
            character: character,
            library: library,
            selected: selectedIds.contains(character.id),
            languageCode: languageCode,
            onTap: () => onSelected(character.id),
            onEdit: library.root == null ? null : () => onImport(character),
          ),
      ],
    );
  }
}

class _CharacterTile extends StatelessWidget {
  const _CharacterTile({
    required this.character,
    required this.library,
    required this.onEdit,
    required this.selected,
    required this.languageCode,
    required this.onTap,
  });

  final PetCharacter character;
  final PetLibrary library;
  final VoidCallback? onEdit;
  final bool selected;
  final String languageCode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = character.nameFor(languageCode);
    final preview = library.artwork(character, 0, 'idle1');
    final zh = languageCode.startsWith('zh');
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      child: InkWell(
        onTap: onTap,
        onLongPress: onEdit,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 98,
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFEDE5D8) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? const Color(0xFF8A6D3B)
                  : const Color(0xFFD8D2C8),
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(children: [
                SizedBox.square(
                  dimension: 68,
                  child: preview == null
                      ? Image.asset(character.idle1, fit: BoxFit.contain, cacheWidth: 160)
                      : Image.file(preview, fit: BoxFit.contain, cacheWidth: 160,
                          errorBuilder: (_, __, ___) => Image.asset(character.idle1)),
                ),
                if (selected)
                  const Positioned(right: 0, top: 0, child: Icon(
                    Icons.check_circle, size: 18, color: Color(0xFF8A6D3B),
                  )),
              ]),
              const SizedBox(height: 6),
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.black87,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              if (onEdit != null)
                InkWell(
                  onTap: onEdit,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Text(character.forms == 2 ? (zh ? '双形态动作' : 'Two forms')
                        : (zh ? '编辑动作' : 'Edit poses'),
                      style: const TextStyle(fontSize: 12, color: Color(0xFF77572B))),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
