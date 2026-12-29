import 'package:material_ui/material_ui.dart';
import '../../shared/theme.dart';
import 'vibe_color_picker.dart';

Future<VibeTheme?> showThemeEditor(
  BuildContext context, {
  VibeTheme? existing,
}) {
  return showDialog<VibeTheme>(
    context: context,
    builder: (_) => _ThemeEditorDialog(existing: existing),
  );
}

class _ThemeEditorDialog extends StatefulWidget {
  final VibeTheme? existing;
  const _ThemeEditorDialog({this.existing});

  @override
  State<_ThemeEditorDialog> createState() => _ThemeEditorDialogState();
}

class _ThemeEditorDialogState extends State<_ThemeEditorDialog> {
  late TextEditingController _nameCtrl;
  late Brightness _brightness;
  late GridStyle _gridStyle;
  late Map<String, Color> _colors;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? 'Своя тема');
    _brightness = e?.brightness ?? Brightness.dark;
    _gridStyle = e?.gridStyle ?? GridStyle.dot;
    final src = e?.colors ?? VibeTheme.original.colors;
    _colors = {
      'bg': src.bg,
      'canvasBg': src.canvasBg,
      'card': src.card,
      'cardBorder': src.cardBorder,
      'accent': src.accent,
      'text': src.text,
      'textDim': src.textDim,
      'grid': src.grid,
      'selection': src.selection,
      'link': src.link,
    };
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickColor(String key) async {
    final result = await pickVibeColor(context, _colors[key]!);
    if (result != null) setState(() => _colors[key] = result);
  }

  VibeColors _buildColors() => VibeColors(
        bg: _colors['bg']!,
        canvasBg: _colors['canvasBg']!,
        card: _colors['card']!,
        cardBorder: _colors['cardBorder']!,
        accent: _colors['accent']!,
        text: _colors['text']!,
        textDim: _colors['textDim']!,
        grid: _colors['grid']!,
        selection: _colors['selection']!,
        link: _colors['link']!,
      );

  static const _labels = {
    'bg': 'Фон приложения',
    'canvasBg': 'Фон холста',
    'card': 'Карточка',
    'cardBorder': 'Граница карточки',
    'accent': 'Акцент',
    'text': 'Текст',
    'textDim': 'Второстепенный текст',
    'grid': 'Сетка',
    'selection': 'Выделение',
    'link': 'Связи',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final preview = VibeTheme(
      id: 'preview',
      name: _nameCtrl.text,
      brightness: _brightness,
      gridStyle: _gridStyle,
      colors: _buildColors(),
      isCustom: true,
    );

    return Dialog(
      backgroundColor: colors.card,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 700),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.existing == null
                          ? 'Новая тема'
                          : 'Редактировать тему',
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
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _nameCtrl,
                      onChanged: (_) => setState(() {}),
                      style: TextStyle(color: colors.text),
                      decoration: InputDecoration(
                        labelText: 'Название',
                        labelStyle: TextStyle(color: colors.textDim),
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
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _dropdown<Brightness>(
                            'Яркость',
                            _brightness,
                            [Brightness.dark, Brightness.light],
                            (b) => b == Brightness.dark ? 'Тёмная' : 'Светлая',
                            (v) => setState(() => _brightness = v),
                            colors,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _dropdown<GridStyle>(
                            'Сетка',
                            _gridStyle,
                            GridStyle.values,
                            (g) => g.name,
                            (v) => setState(() => _gridStyle = v),
                            colors,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Цвета',
                      style: TextStyle(
                        color: colors.textDim,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...(_labels.entries.map((e) => _colorRow(e.key, e.value))),
                    const SizedBox(height: 12),
                    Text(
                      'Превью',
                      style: TextStyle(
                        color: colors.textDim,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 90,
                      decoration: BoxDecoration(
                        color: preview.colors.canvasBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: preview.colors.cardBorder),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 34,
                            decoration: BoxDecoration(
                              color: preview.colors.card,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: preview.colors.cardBorder),
                            ),
                            child: Row(
                              children: [
                                const SizedBox(width: 8),
                                Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: preview.colors.accent,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 80,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: preview.colors.text
                                        .withValues(alpha: 0.7),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text('Отмена',
                        style: TextStyle(color: colors.textDim)),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      final name = _nameCtrl.text.trim();
                      if (name.isEmpty) return;
                      final e = widget.existing;
                      final theme = VibeTheme(
                        id: e?.id ??
                            'custom_${DateTime.now().microsecondsSinceEpoch}',
                        name: name,
                        brightness: _brightness,
                        gridStyle: _gridStyle,
                        colors: _buildColors(),
                        isCustom: true,
                      );
                      Navigator.of(context).pop(theme);
                    },
                    child: const Text('Сохранить'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _colorRow(String key, String label) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(color: colors.text, fontSize: 12)),
          ),
          GestureDetector(
            onTap: () => _pickColor(key),
            child: Container(
              width: 40,
              height: 22,
              decoration: BoxDecoration(
                color: _colors[key],
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: colors.cardBorder),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dropdown<T>(
    String label,
    T value,
    List<T> items,
    String Function(T) display,
    ValueChanged<T> onChanged,
    VibeColors colors,
  ) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      dropdownColor: colors.bg,
      style: TextStyle(color: colors.text, fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: colors.textDim, fontSize: 12),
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
      items: items
          .map((v) => DropdownMenuItem<T>(
                value: v,
                child: Text(display(v), style: TextStyle(color: colors.text)),
              ))
          .toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}