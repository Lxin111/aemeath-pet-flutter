import 'package:flutter/material.dart';

import '../models/pet_character.dart';

class CharacterPicker extends StatelessWidget {
  const CharacterPicker({
    super.key,
    required this.characters,
    required this.selectedIds,
    required this.languageCode,
    required this.onSelected,
  });

  final List<PetCharacter> characters;
  final List<String> selectedIds;
  final String languageCode;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final character in characters)
          _CharacterTile(
            character: character,
            selected: selectedIds.contains(character.id),
            languageCode: languageCode,
            onTap: () => onSelected(character.id),
          ),
      ],
    );
  }
}

class _CharacterTile extends StatelessWidget {
  const _CharacterTile({
    required this.character,
    required this.selected,
    required this.languageCode,
    required this.onTap,
  });

  final PetCharacter character;
  final bool selected;
  final String languageCode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = character.nameFor(languageCode);
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      child: InkWell(
        onTap: onTap,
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
              Stack(children: [SizedBox(
                width: 68,
                height: 68,
                child: Image.asset(
                  character.idle1,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.medium,
                ),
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
            ],
          ),
        ),
      ),
    );
  }
}
