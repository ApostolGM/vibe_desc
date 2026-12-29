import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import '../../shared/theme.dart';
import '../cards/card_icon.dart';

Future<String?> pickIcon(BuildContext context, String current) {
  return showDialog<String>(
    context: context,
    builder: (_) => _IconPickerDialog(current: current),
  );
}

class _IconPickerDialog extends StatefulWidget {
  final String current;
  const _IconPickerDialog({required this.current});

  @override
  State<_IconPickerDialog> createState() => _IconPickerDialogState();
}

class _IconPickerDialogState extends State<_IconPickerDialog>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  String _query = '';
  List<String> _userIcons = [];
  final _emojiCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _loadUserIcons();
  }

  @override
  void dispose() {
    _tab.dispose();
    _emojiCtrl.dispose();
    super.dispose();
  }

  void _loadUserIcons() {
    final dir = Directory(
      p.join(Directory.current.path, 'data', 'icons'),
    );
    if (!dir.existsSync()) {
      _userIcons = [];
      return;
    }
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) {
          final ext = p.extension(f.path).toLowerCase();
          return ext == '.svg' || ext == '.png';
        })
        .map((f) => p.basename(f.path))
        .toList()
      ..sort();
    _userIcons = files;
  }

  Future<void> _addUserIcon() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['svg', 'png'],
    );
    if (result == null || result.files.isEmpty) return;
    final path = result.files.first.path;
    if (path == null) return;
    final dir = Directory(
      p.join(Directory.current.path, 'data', 'icons'),
    );
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final name = p.basename(path);
    final dest = File(p.join(dir.path, name));
    File(path).copySync(dest.path);
    setState(_loadUserIcons);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final q = _query.trim().toLowerCase();
    final keys = IconRegistry.materialKeys
        .where((k) => q.isEmpty || k.contains(q))
        .toList();

    return Dialog(
      backgroundColor: colors.card,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Выбрать иконку',
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: colors.textDim, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TabBar(
                controller: _tab,
                labelColor: colors.accent,
                unselectedLabelColor: colors.textDim,
                indicatorColor: colors.accent,
                tabs: const [
                  Tab(text: 'Material'),
                  Tab(text: 'Свои'),
                  Tab(text: 'Эмодзи'),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: TabBarView(
                controller: _tab,
                children: [
                  _materialTab(keys, colors),
                  _userTab(colors),
                  _emojiTab(colors),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _materialTab(List<String> keys, VibeColors colors) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: TextField(
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(color: colors.text, fontSize: 13),
            cursorColor: colors.accent,
            decoration: InputDecoration(
              hintText: 'Поиск по имени…',
              hintStyle: TextStyle(color: colors.textDim, fontSize: 13),
              prefixIcon:
                  Icon(Icons.search, size: 16, color: colors.textDim),
              filled: true,
              fillColor: colors.bg,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(color: colors.cardBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(color: colors.cardBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(color: colors.accent),
              ),
            ),
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 8,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
            ),
            itemCount: keys.length,
            itemBuilder: (_, i) {
              final k = keys[i];
              final ref = 'mat:$k';
              final selected = widget.current == ref;
              return GestureDetector(
                onTap: () => Navigator.of(context).pop(ref),
                child: Container(
                  decoration: BoxDecoration(
                    color: selected
                        ? colors.accent.withValues(alpha: 0.15)
                        : colors.bg,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: selected ? colors.accent : colors.cardBorder,
                    ),
                  ),
                  child: Icon(
                    IconRegistry.material[k],
                    size: 20,
                    color: selected ? colors.accent : colors.text,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _userTab(VibeColors colors) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'data/icons/ — свои файлы SVG/PNG',
                  style: TextStyle(color: colors.textDim, fontSize: 12),
                ),
              ),
              TextButton.icon(
                onPressed: _addUserIcon,
                icon: Icon(Icons.add, size: 16, color: colors.accent),
                label: Text('Добавить',
                    style: TextStyle(color: colors.accent, fontSize: 12)),
              ),
            ],
          ),
        ),
        Expanded(
          child: _userIcons.isEmpty
              ? Center(
                  child: Text(
                    'Пока нет своих иконок',
                    style: TextStyle(color: colors.textDim),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 6,
                    crossAxisSpacing: 6,
                    mainAxisSpacing: 6,
                  ),
                  itemCount: _userIcons.length,
                  itemBuilder: (_, i) {
                    final name = _userIcons[i];
                    final ref = 'svg:data/icons/$name';
                    final selected = widget.current == ref;
                    return GestureDetector(
                      onTap: () => Navigator.of(context).pop(ref),
                      child: Container(
                        decoration: BoxDecoration(
                          color: colors.bg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: selected
                                ? colors.accent
                                : colors.cardBorder,
                          ),
                        ),
                        padding: const EdgeInsets.all(6),
                        child: CardIcon(
                          iconRef: ref,
                          size: 24,
                          color: colors.text,
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _emojiTab(VibeColors colors) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Введи эмодзи:',
            style: TextStyle(color: colors.textDim, fontSize: 12),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _emojiCtrl,
                  maxLength: 4,
                  style: TextStyle(color: colors.text, fontSize: 20),
                  decoration: InputDecoration(
                    hintText: '💡',
                    hintStyle: TextStyle(color: colors.textDim, fontSize: 18),
                    filled: true,
                    fillColor: colors.bg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: BorderSide(color: colors.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: BorderSide(color: colors.cardBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: BorderSide(color: colors.accent),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () {
                  final text = _emojiCtrl.text.trim();
                  if (text.isEmpty) return;
                  Navigator.of(context).pop('emoji:$text');
                },
                child: const Text('Выбрать'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: const ['💡', '📌', '✅', '🔥', '⭐', '📁', '🧠', '📝']
                .map((e) => GestureDetector(
                      onTap: () => Navigator.of(context).pop('emoji:$e'),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: colors.bg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: colors.cardBorder),
                        ),
                        child: Text(e, style: const TextStyle(fontSize: 20)),
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}