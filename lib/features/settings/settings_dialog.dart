import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../shared/theme.dart';
import 'hotkey.dart';
import 'settings_store.dart';

class SettingsDialog extends StatefulWidget {
  const SettingsDialog({super.key});

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  HotkeyAction? _capturing;

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    if (event is KeyDownEvent) {
      final b = HotkeyBinding.fromKeyEvent(event);
      if (b != null) {
        final action = _capturing!;
        HardwareKeyboard.instance.removeHandler(_onKey);
        WidgetsBinding.instance.addPostFrameCallback((_) => _apply(action, b));
      }
    }
    return true;
  }

  void _startCapture(HotkeyAction action) {
    if (_capturing != null) {
      HardwareKeyboard.instance.removeHandler(_onKey);
    }
    setState(() => _capturing = action);
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  Future<void> _apply(HotkeyAction action, HotkeyBinding binding) async {
    if (!mounted) return;
    final settings = context.read<SettingsStore>();
    final colors = context.colors;
    final conflict = settings.findConflict(action, binding);
    if (conflict == null) {
      settings.setHotkey(action, binding);
      setState(() => _capturing = null);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.card,
        title: Text('Комбинация занята',
            style: TextStyle(color: colors.text, fontSize: 16)),
        content: Text(
          'Комбинация уже используется для «${conflict.title}». Назначить всё равно?',
          style: TextStyle(color: colors.text),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Отмена', style: TextStyle(color: colors.textDim)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Назначить', style: TextStyle(color: colors.accent)),
          ),
        ],
      ),
    );
    if (ok == true) settings.setHotkey(action, binding);
    if (mounted) setState(() => _capturing = null);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsStore>();
    final colors = context.colors;

    return Dialog(
      backgroundColor: colors.card,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 640),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Настройки',
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    autofocus: true,
                    icon: Icon(Icons.close, color: colors.textDim),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('Тема', colors),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: VibeTheme.all
                          .map((t) => _themeTile(t, settings, colors))
                          .toList(),
                    ),
                    const SizedBox(height: 16),
                    _sectionTitle('Выравнивание', colors),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Прилипание к сетке и карточкам',
                            style:
                                TextStyle(color: colors.text, fontSize: 13),
                          ),
                        ),
                        Switch(
                          value: settings.snapEnabled,
                          onChanged: settings.setSnapEnabled,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _sectionTitle('Хоткеи', colors),
                    ...HotkeyAction.values
                        .map((a) => _hotkeyRow(a, settings, colors)),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: settings.resetHotkeys,
                        child: const Text('Сбросить хоткеи'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text, VibeColors colors) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 8),
        child: Text(
          text,
          style: TextStyle(
            color: colors.textDim,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      );

  Widget _themeTile(VibeTheme t, SettingsStore settings, VibeColors colors) {
    final selected = settings.themeId == t.id;
    final c = t.colors;
    return GestureDetector(
      onTap: () => settings.setTheme(t.id),
      child: Container(
        width: 120,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: c.canvasBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? c.accent : colors.cardBorder,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _swatch(c.bg),
                _swatch(c.card),
                _swatch(c.accent),
              ],
            ),
            const SizedBox(height: 6),
            Text(t.name, style: TextStyle(color: c.text, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _swatch(Color color) => Container(
        width: 16,
        height: 16,
        margin: const EdgeInsets.only(right: 4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.black26),
        ),
      );

  Widget _hotkeyRow(
      HotkeyAction action, SettingsStore settings, VibeColors colors) {
    final capturing = _capturing == action;
    final label =
        capturing ? 'Нажмите комбинацию…' : settings.bindingFor(action).label;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              action.title,
              style: TextStyle(color: colors.text, fontSize: 13),
            ),
          ),
          GestureDetector(
            onTap: () => _startCapture(action),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: capturing
                    ? colors.accent.withValues(alpha: 0.2)
                    : colors.bg,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: capturing ? colors.accent : colors.cardBorder,
                ),
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: capturing ? colors.accent : colors.text,
                  fontSize: 12,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}