import 'package:material_ui/material_ui.dart';
import '../../shared/theme.dart';
import '../cards/card_icon.dart';
import '../cards/card_type_model.dart';
import 'icon_picker_dialog.dart';
import 'vibe_color_picker.dart';

Future<CardTypeModel?> showCardTypeEditor(
  BuildContext context, {
  CardTypeModel? existing,
}) {
  return showDialog<CardTypeModel>(
    context: context,
    builder: (_) => _CardTypeEditorDialog(existing: existing),
  );
}

class _CardTypeEditorDialog extends StatefulWidget {
  final CardTypeModel? existing;
  const _CardTypeEditorDialog({this.existing});

  @override
  State<_CardTypeEditorDialog> createState() => _CardTypeEditorDialogState();
}

class _CardTypeEditorDialogState extends State<_CardTypeEditorDialog> {
  late TextEditingController _nameCtrl;
  late String _iconRef;
  late Color _accent;
  late Color _bg;
  late Color _text;
  late bool _tintable;
  late bool _isMain;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? 'Новый тип');
    _iconRef = e?.iconRef ?? 'mat:description';
    _accent = Color(e?.accentColor ?? 0xFF6FA89A);
    _bg = Color(e?.bgColor ?? 0xFF232833);
    _text = Color(e?.textColor ?? 0xFFE8EBF2);
    _tintable = e?.tintable ?? true;
    _isMain = e?.isMain ?? false;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickColor(Color current, ValueChanged<Color> onChanged) async {
    final result = await pickVibeColor(context, current);
    if (result != null) onChanged(result);
  }

  Future<void> _pickIcon() async {
    final picked = await pickIcon(context, _iconRef);
    if (picked != null) setState(() => _iconRef = picked);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Dialog(
      backgroundColor: colors.card,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 660),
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
                          ? 'Новый тип карточки'
                          : 'Редактировать тип',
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
                    _label('Название', colors),
                    TextField(
                      controller: _nameCtrl,
                      onChanged: (_) => setState(() {}),
                      style: TextStyle(color: colors.text),
                      decoration: _inputDeco(colors),
                    ),
                    const SizedBox(height: 14),
                    _label('Иконка', colors),
                    Row(
                      children: [
                        GestureDetector(
                          onTap: _pickIcon,
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: _accent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: CardIcon(
                                iconRef: _iconRef,
                                size: 30,
                                color: Colors.white,
                                tintable: _tintable,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _iconRef,
                            style: TextStyle(
                              color: colors.textDim,
                              fontSize: 12,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _pickIcon,
                          child: Text('Изменить',
                              style: TextStyle(color: colors.accent)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _label('Цвета', colors),
                    _colorRow('Акцент', _accent,
                        (c) => setState(() => _accent = c)),
                    _colorRow('Фон', _bg, (c) => setState(() => _bg = c)),
                    _colorRow('Текст', _text, (c) => setState(() => _text = c)),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Перекрашивать иконку в акцент',
                            style: TextStyle(color: colors.text, fontSize: 13),
                          ),
                        ),
                        Switch(
                          value: _tintable,
                          onChanged: (v) => setState(() => _tintable = v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Основная карточка',
                                style:
                                    TextStyle(color: colors.text, fontSize: 13),
                              ),
                              Text(
                                'Показывать кнопку над тулбаром',
                                style: TextStyle(
                                    color: colors.textDim, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _isMain,
                          onChanged: (v) => setState(() => _isMain = v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _label('Превью', colors),
                    Container(
                      width: double.infinity,
                      height: 60,
                      decoration: BoxDecoration(
                        color: _bg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.cardBorder),
                      ),
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _accent,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Center(
                              child: CardIcon(
                                iconRef: _iconRef,
                                size: 22,
                                color: Colors.white,
                                tintable: _tintable,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _nameCtrl.text.isEmpty
                                  ? 'Карточка'
                                  : _nameCtrl.text,
                              style: TextStyle(color: _text, fontSize: 14),
                              overflow: TextOverflow.ellipsis,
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
                      final type = CardTypeModel(
                        id: e?.id ??
                            '${DateTime.now().microsecondsSinceEpoch}_t',
                        name: name,
                        iconRef: _iconRef,
                        accentColor: _accent.toARGB32(),
                        bgColor: _bg.toARGB32(),
                        textColor: _text.toARGB32(),
                        tintable: _tintable,
                        sortOrder: e?.sortOrder ?? 0,
                        isMain: _isMain,
                      );
                      Navigator.of(context).pop(type);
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

  Widget _label(String text, VibeColors colors) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 4),
        child: Text(
          text.toUpperCase(),
          style: TextStyle(
            color: colors.textDim,
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      );

  InputDecoration _inputDeco(VibeColors colors) => InputDecoration(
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
      );

  Widget _colorRow(String label, Color current, ValueChanged<Color> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(color: context.colors.text, fontSize: 13)),
          ),
          GestureDetector(
            onTap: () => _pickColor(current, onChanged),
            child: Container(
              width: 36,
              height: 24,
              decoration: BoxDecoration(
                color: current,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: context.colors.cardBorder),
              ),
            ),
          ),
        ],
      ),
    );
  }
}