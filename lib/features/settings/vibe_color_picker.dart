import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../shared/theme.dart';

Future<Color?> pickVibeColor(BuildContext context, Color initial) {
  return showDialog<Color>(
    context: context,
    builder: (_) => _VibeColorPickerDialog(initial: initial),
  );
}

class _VibeColorPickerDialog extends StatefulWidget {
  final Color initial;
  const _VibeColorPickerDialog({required this.initial});

  @override
  State<_VibeColorPickerDialog> createState() => _VibeColorPickerDialogState();
}

class _VibeColorPickerDialogState extends State<_VibeColorPickerDialog> {
  late HSVColor _hsv;
  late TextEditingController _hexCtrl;

  static const List<Color> _presets = [
    Color(0xFF000000), Color(0xFF1E1E1E), Color(0xFF3A3A3A), Color(0xFF6E7685),
    Color(0xFFE8EBF2), Color(0xFFFFFFFF),
    Color(0xFFE53935), Color(0xFFFB8C00), Color(0xFFFDD835), Color(0xFF43A047),
    Color(0xFF00897B), Color(0xFF1E88E5), Color(0xFF3949AB), Color(0xFF8E24AA),
    Color(0xFFD81B60), Color(0xFF6D4C41),
    Color(0xFF42A5F5), Color(0xFFFFA726), Color(0xFF66BB6A), Color(0xFF6FA89A),
    Color(0xFFA78BFA), Color(0xFFB5653A), Color(0xFF8C9EFF), Color(0xFFCBB694),
  ];

  @override
  void initState() {
    super.initState();
    _hsv = HSVColor.fromColor(widget.initial);
    _hexCtrl = TextEditingController(text: _toHex(widget.initial));
  }

  @override
  void dispose() {
    _hexCtrl.dispose();
    super.dispose();
  }

  String _toHex(Color c) =>
      '#${c.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

  Color get _color => _hsv.toColor();

  void _setHsv(HSVColor hsv) {
    setState(() {
      _hsv = hsv;
      _hexCtrl.text = _toHex(hsv.toColor());
    });
  }

  void _applyHex(String raw) {
    final s = raw.replaceAll('#', '').trim();
    if (s.length == 6) {
      final v = int.tryParse('FF$s', radix: 16);
      if (v != null) _setHsv(HSVColor.fromColor(Color(v)));
    } else if (s.length == 8) {
      final v = int.tryParse(s, radix: 16);
      if (v != null) _setHsv(HSVColor.fromColor(Color(v)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final c = _color;
    return Dialog(
      backgroundColor: colors.card,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Выбрать цвет',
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
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: c,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: colors.cardBorder),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _hexCtrl,
                          style: TextStyle(
                            color: colors.text,
                            fontSize: 13,
                            fontFamily: 'monospace',
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9a-fA-F#]')),
                            LengthLimitingTextInputFormatter(7),
                          ],
                          onChanged: _applyHex,
                          decoration: InputDecoration(
                            labelText: 'HEX',
                            labelStyle: TextStyle(
                                color: colors.textDim, fontSize: 11),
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
                    ],
                  ),
                  const SizedBox(height: 12),
                  _sliderRow(
                    'H',
                    _hsv.hue,
                    0,
                    360,
                    (v) => _setHsv(_hsv.withHue(v)),
                    colors,
                    gradient: const LinearGradient(colors: [
                      Color(0xFFFF0000),
                      Color(0xFFFFFF00),
                      Color(0xFF00FF00),
                      Color(0xFF00FFFF),
                      Color(0xFF0000FF),
                      Color(0xFFFF00FF),
                      Color(0xFFFF0000),
                    ]),
                  ),
                  _sliderRow(
                    'S',
                    _hsv.saturation,
                    0,
                    1,
                    (v) => _setHsv(_hsv.withSaturation(v)),
                    colors,
                    gradient: LinearGradient(colors: [
                      Colors.white,
                      HSVColor.fromAHSV(1, _hsv.hue, 1, 1).toColor(),
                    ]),
                  ),
                  _sliderRow(
                    'V',
                    _hsv.value,
                    0,
                    1,
                    (v) => _setHsv(_hsv.withValue(v)),
                    colors,
                    gradient: LinearGradient(colors: [
                      Colors.black,
                      HSVColor.fromAHSV(1, _hsv.hue, _hsv.saturation, 1)
                          .toColor(),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Пресеты',
                    style: TextStyle(
                      color: colors.textDim,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _presets.map((p) {
                      final selected = p.toARGB32() == c.toARGB32();
                      return GestureDetector(
                        onTap: () => _setHsv(HSVColor.fromColor(p)),
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: p,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: selected
                                  ? colors.accent
                                  : colors.cardBorder,
                              width: selected ? 2 : 1,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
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
                    onPressed: () => Navigator.of(context).pop(c),
                    child: const Text('OK'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sliderRow(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
    VibeColors colors, {
    required LinearGradient gradient,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 16,
          child: Text(
            label,
            style: TextStyle(
              color: colors.textDim,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 28,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  height: 10,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    gradient: gradient,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: colors.cardBorder),
                  ),
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 10,
                    activeTrackColor: Colors.transparent,
                    inactiveTrackColor: Colors.transparent,
                    thumbColor: Colors.white,
                    overlayColor: colors.accent.withValues(alpha: 0.2),
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 6),
                    overlayShape:
                        const RoundSliderOverlayShape(overlayRadius: 12),
                  ),
                  child: Slider(
                    value: value.clamp(min, max),
                    min: min,
                    max: max,
                    onChanged: onChanged,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(
          width: 32,
          child: Text(
            label == 'H' ? '${value.round()}°' : value.toStringAsFixed(2),
            textAlign: TextAlign.right,
            style: TextStyle(color: colors.textDim, fontSize: 10),
          ),
        ),
      ],
    );
  }
}