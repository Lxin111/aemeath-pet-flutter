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
  int revision = 0;
  bool get zh => Localizations.localeOf(context).languageCode == 'zh';

  Future<void> _pick(int form, String action) async {
    setState(() => busy = true);
    try {
      if (!await widget.library.pick(widget.pet, form, action)) return;
      revision++;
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
    final labels = zh
        ? ['待机 1', '待机 2', '待机 3', '待机 4', '移动', '拖拽']
        : ['Idle 1', 'Idle 2', 'Idle 3', 'Idle 4', 'Move', 'Drag'];
    return Scaffold(
      backgroundColor: const Color(0xFFF5F3EF),
      appBar: AppBar(title: Text(pet.nameFor(zh ? 'zh' : 'en'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(zh ? '已内置全部动作。点击图片可替换为 GIF、PNG 或 WebP（每张不超过 8 MB，最长边 2048 像素）。长按自定义图片恢复内置动作。'
            : 'All actions are included. Tap to replace a pose with a GIF, PNG or WebP (up to 8 MB, 2048 px per side). Hold a custom pose to restore the default.'),
        if (pet.forms == 2)
          Padding(padding: const EdgeInsets.only(top: 10), child: Text(zh
              ? '双形态：每次移动结束后切换形态，再轮播该形态的四个待机动作。'
              : 'Forms alternate on arrival. Each has four idle poses, movement and drag.')),
        for (var form = 0; form < pet.forms; form++) ...[
          const SizedBox(height: 20),
          if (pet.forms > 1) Text(form == 0 ? (zh ? '白形态' : 'Light form')
              : (zh ? '黑形态' : 'Dark form'),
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
                  onLongPress: busy || file == null ? null : () async {
                    await file.delete();
                    await ResizeImage(FileImage(file), width: 160).evict();
                    if (mounted) setState(() {});
                  },
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    SizedBox.square(dimension: 72, child: file == null
                        ? Image.asset(pet.asset(action, form: form), cacheWidth: 160)
                        : Image.file(file, cacheWidth: 160, key: ValueKey(revision),
                            errorBuilder: (_, __, ___) => Image.asset(pet.asset(action, form: form)))),
                    Text('${labels[index]}${file == null ? '' : ' ✎'}'),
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
          onPressed: busy ? null : () => Navigator.pop(context, true),
          child: Text(zh ? '使用此角色' : 'Use this pet'),
        ),
      )),
    );
  }
}
