import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/pet_character.dart';
import '../models/pet_library.dart';

class PetImportPage extends StatefulWidget {
  const PetImportPage({super.key, required this.pet, required this.library});
  final PetCharacter pet;
  final PetLibrary library;

  @override
  State<PetImportPage> createState() => _PetImportPageState();
}

class _PetImportPageState extends State<PetImportPage> {
  bool busy = false;
  bool get zh => Localizations.localeOf(context).languageCode == 'zh';

  Future<void> _pick(int form, String action) async {
    setState(() => busy = true);
    try {
      if (!await widget.library.pick(widget.pet, form, action)) return;
      final file = widget.library.artwork(widget.pet, form, action);
      if (file != null) {
        await ResizeImage(FileImage(file), width: 160).evict();
      }
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(zh
            ? '导入失败，请检查文件格式、大小和尺寸。'
            : 'Import failed. Check file type, size and dimensions.')));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pet = widget.pet;
    final ready = widget.library.ready(pet);
    final labels = zh
        ? ['待机 1 *', '待机 2', '待机 3', '待机 4', '移动', '拖拽']
        : ['Idle 1 *', 'Idle 2', 'Idle 3', 'Idle 4', 'Move', 'Drag'];
    return Scaffold(
      backgroundColor: const Color(0xFFF5F3EF),
      appBar: AppBar(title: Text(pet.nameFor(zh ? 'zh' : 'en'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(zh ? '点选动作导入 GIF、PNG 或 WebP（每张不超过 8 MB，最长边 2048 像素）。每种形态至少导入待机 1，其余空位沿用该图。'
            : 'Tap a slot to import GIF, PNG or WebP (up to 8 MB and 2048 px per side). Idle 1 is required for each form and fills empty slots.'),
        if (pet.forms == 2)
          Padding(padding: const EdgeInsets.only(top: 10), child: Text(zh
              ? '双形态：每次移动结束后切换形态，再轮播该形态的四个待机动作。'
              : 'Forms alternate on arrival. Each has four idle poses, movement and drag.')),
        for (var form = 0; form < pet.forms; form++) ...[
          const SizedBox(height: 20),
          if (pet.forms > 1) Text('${zh ? '形态' : 'Form'} ${form + 1}',
              style: Theme.of(context).textTheme.titleMedium),
          GridView.builder(
            padding: const EdgeInsets.symmetric(vertical: 10),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 150, mainAxisExtent: 116,
              mainAxisSpacing: 8, crossAxisSpacing: 8,
            ),
            itemCount: PetLibrary.actions.length,
            itemBuilder: (context, index) {
              final action = PetLibrary.actions[index];
              final file = widget.library.artwork(pet, form, action);
              return Material(
                borderRadius: BorderRadius.circular(12), color: Colors.white,
                child: InkWell(
                  onTap: busy ? null : () => _pick(form, action),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    SizedBox.square(dimension: 72, child: file == null
                        ? const Icon(Icons.add, color: Color(0xFF8A6D3B))
                        : Image.file(file, cacheWidth: 160, key: ValueKey(file.lastModifiedSync()))),
                    Text(labels[index]),
                  ]),
                ),
              );
            },
          ),
        ],
      ]),
      bottomNavigationBar: SafeArea(child: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton(
          onPressed: ready && !busy ? () => Navigator.pop(context, true) : null,
          child: Text(ready ? (zh ? '使用此角色' : 'Use this pet')
              : (zh ? '请先补齐带 * 的动作' : 'Fill required slots first')),
        ),
      )),
    );
  }
}
