import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../shared/theme.dart';
import '../cards/card_icon.dart';
import '../cards/card_type_model.dart';
import '../workspace/workspace_store.dart';
import 'card_type_editor_dialog.dart';
import 'hotkey.dart';
import 'settings_store.dart';
import 'theme_editor_dialog.dart';

class SettingsDialog extends StatefulWidget {
  const SettingsDialog({super.key});

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  int _tab = 0;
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
        Future.microtask(() => _apply(action, b));
      }
    }
    return true;
  }

  void _startCapture(HotkeyAction action) {
    if (_capturing != null) {
      HardwareKeyboard.instance.removeHandler(_onKey);
    }
    FocusManager.instance.primaryFocus?.unfocus();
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
    final colors = context.colors;
    return PopScope(
      canPop: _capturing == null,
      child: ExcludeFocus(
        excluding: _capturing != null,
        child: Dialog(
          backgroundColor: colors.card,
          insetPadding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820, maxHeight: 620),
            child: Row(
              children: [
                _sidebar(colors),
                Expanded(child: _content(colors)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sidebar(VibeColors colors) {
    return Container(
      width: 180,
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: const BorderRadius.horizontal(left: Radius.circular(4)),
        border: Border(
          right: BorderSide(color: colors.cardBorder),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Text(
              'Настройки',
              style: TextStyle(
                color: colors.text,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          _tabButton(0, 'Оформление', Icons.palette_outlined, colors),
          _tabButton(1, 'Системные', Icons.settings_outlined, colors),
          _tabButton(2, 'Хоткеи', Icons.keyboard_outlined, colors),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.all(12),
            child: IconButton(
              icon: Icon(Icons.close, color: colors.textDim, size: 20),
              onPressed: () => Navigator.of(context).pop(),
              tooltip: 'Закрыть',
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabButton(int idx, String label, IconData icon, VibeColors colors) {
    final selected = _tab == idx;
    return InkWell(
      onTap: () => setState(() => _tab = idx),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? colors.card : null,
          border: Border(
            left: BorderSide(
              color: selected ? colors.accent : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                size: 16, color: selected ? colors.accent : colors.textDim),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                color: selected ? colors.text : colors.textDim,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(VibeColors colors) {
    Widget body;
    switch (_tab) {
      case 0:
        body = _appearanceTab();
        break;
      case 1:
        body = _systemTab();
        break;
      default:
        body = _hotkeysTab();
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: body,
    );
  }

  // ============ Appearance ============

  Widget _appearanceTab() {
    final settings = context.watch<SettingsStore>();
    final store = context.watch<WorkspaceStore>();
    final colors = context.colors;
    final wsThemeId = store.activeWorkspace?.themeId;
    final allThemes = settings.allThemes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _section('Тема приложения', colors),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: allThemes.map((t) {
            final selected = settings.themeId == t.id;
            return _themePreview(
              t,
              selected,
              () => settings.setTheme(t.id),
              onDelete: t.isCustom
                  ? () => settings.deleteCustomTheme(t.id)
                  : null,
              onEdit: t.isCustom
                  ? () async {
                      final edited = await showThemeEditor(
                        context,
                        existing: t,
                      );
                      if (edited != null) {
                        await settings.saveCustomTheme(edited);
                      }
                    }
                  : null,
            );
          }).toList()
            ..add(_addThemeTile(settings, colors)),
        ),
        const SizedBox(height: 24),
        _section('Тема холста', colors),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: colors.bg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.cardBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Закрепить тему за текущим пространством',
                      style: TextStyle(color: colors.text, fontSize: 13),
                    ),
                    Text(
                      'Иначе используется тема приложения',
                      style: TextStyle(color: colors.textDim, fontSize: 11),
                    ),
                  ],
                ),
              ),
              DropdownButton<String?>(
                value: wsThemeId,
                dropdownColor: colors.card,
                style: TextStyle(color: colors.text, fontSize: 13),
                underline: const SizedBox.shrink(),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Как приложение',
                        style: TextStyle(color: colors.text, fontSize: 13)),
                  ),
                  ...allThemes.map((t) => DropdownMenuItem<String?>(
                        value: t.id,
                        child: Text(t.name,
                            style:
                                TextStyle(color: colors.text, fontSize: 13)),
                      )),
                ],
                onChanged: (v) => store.setWorkspaceTheme(v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _section('Типы карточек', colors),
        const SizedBox(height: 8),
        ...store.cardTypes.map((t) => _cardTypeRow(t, store, colors)),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          onPressed: () async {
            final type = await showCardTypeEditor(context);
            if (type != null) await store.saveCardType(type);
          },
          icon: Icon(Icons.add, size: 16, color: colors.accent),
          label: Text('Добавить тип',
              style: TextStyle(color: colors.accent, fontSize: 12)),
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: colors.cardBorder),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
        ),
      ],
    );
  }

  Widget _section(String title, VibeColors colors) => Text(
        title.toUpperCase(),
        style: TextStyle(
          color: colors.textDim,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      );

  Widget _themePreview(
    VibeTheme t,
    bool selected,
    VoidCallback onTap, {
    VoidCallback? onDelete,
    VoidCallback? onEdit,
  }) {
    return Stack(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 140,
            height: 110,
            decoration: BoxDecoration(
              color: t.colors.canvasBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? t.colors.accent : t.colors.cardBorder,
                width: selected ? 2 : 1,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 34,
                    decoration: BoxDecoration(
                      color: t.colors.card,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: t.colors.cardBorder),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: t.colors.accent,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          width: 60,
                          height: 5,
                          decoration: BoxDecoration(
                            color: t.colors.text.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          t.name,
                          style: TextStyle(
                            color: t.colors.text,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (selected)
                        Icon(Icons.check, size: 12, color: t.colors.accent),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (onEdit != null || onDelete != null)
          Positioned(
            top: -6,
            right: -6,
            child: Row(
              children: [
                if (onEdit != null) _miniBtn(Icons.edit_outlined, onEdit),
                if (onDelete != null) _miniBtn(Icons.delete_outline, onDelete),
              ],
            ),
          ),
      ],
    );
  }

  Widget _miniBtn(IconData icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(left: 4),
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: context.colors.card,
            shape: BoxShape.circle,
            border: Border.all(color: context.colors.cardBorder),
          ),
          child: Icon(icon, size: 12, color: context.colors.textDim),
        ),
      );

  Widget _addThemeTile(SettingsStore settings, VibeColors colors) {
    return GestureDetector(
      onTap: () async {
        final t = await showThemeEditor(context);
        if (t != null) await settings.saveCustomTheme(t);
      },
      child: Container(
        width: 140,
        height: 110,
        decoration: BoxDecoration(
          color: colors.bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colors.cardBorder),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add, color: colors.textDim, size: 22),
              const SizedBox(height: 4),
              Text('Своя тема',
                  style: TextStyle(color: colors.textDim, fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cardTypeRow(CardTypeModel t, WorkspaceStore store, VibeColors colors) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: Color(t.accentColor),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: CardIcon(
                iconRef: t.iconRef,
                size: 16,
                color: Colors.white,
                tintable: t.tintable,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              t.name + (t.isMain ? '  •  над тулбаром' : ''),
              style: TextStyle(color: colors.text, fontSize: 13),
            ),
          ),
          IconButton(
            icon: Icon(Icons.edit_outlined, size: 16, color: colors.textDim),
            onPressed: () async {
              final edited = await showCardTypeEditor(context, existing: t);
              if (edited != null) await store.saveCardType(edited);
            },
            tooltip: 'Редактировать',
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            icon: Icon(Icons.delete_outline, size: 16, color: colors.textDim),
            onPressed: () => _confirmDeleteType(t, store),
            tooltip: 'Удалить',
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteType(CardTypeModel t, WorkspaceStore store) async {
    final colors = context.colors;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.card,
        title: Text('Удалить тип «${t.name}»?',
            style: TextStyle(color: colors.text, fontSize: 15)),
        content: Text(
          'Карточки с этим типом останутся, но станут без типа.',
          style: TextStyle(color: colors.text),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Отмена', style: TextStyle(color: colors.textDim)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Удалить', style: TextStyle(color: colors.accent)),
          ),
        ],
      ),
    );
    if (ok == true) await store.deleteCardType(t.id);
  }

  // ============ System ============

  Widget _systemTab() {
    final settings = context.watch<SettingsStore>();
    final colors = context.colors;
    final steps = <double>{
      10.0,
      25.0,
      50.0,
      100.0,
      settings.snapGridStep,
    }.toList()
      ..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _section('Интерфейс', colors),
        const SizedBox(height: 8),
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: colors.bg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.cardBorder),
          ),
          child: Column(
            children: [
              _switchRow(
                title: 'Звуки',
                subtitle: 'Короткие сигналы на действия',
                value: settings.soundEnabled,
                onChanged: settings.setSoundEnabled,
                colors: colors,
              ),
              Divider(height: 1, color: colors.cardBorder),
              _switchRow(
                title: 'Анимации',
                subtitle: 'Плавное появление и переходы (250 мс)',
                value: settings.animationsEnabled,
                onChanged: settings.setAnimationsEnabled,
                colors: colors,
              ),
            ],
          ),
        ),
        _section('Выравнивание', colors),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: colors.bg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.cardBorder),
          ),
          child: Column(
            children: [
              _switchRow(
                title: 'Выравнивание',
                subtitle: 'Прилипание к сетке и карточкам',
                value: settings.snapEnabled,
                onChanged: settings.setSnapEnabled,
                colors: colors,
              ),
              if (settings.snapEnabled) ...[
                Divider(height: 1, color: colors.cardBorder),
                _switchRow(
                  title: 'К сетке',
                  value: settings.snapToGrid,
                  onChanged: settings.setSnapToGrid,
                  colors: colors,
                ),
                if (settings.snapToGrid)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('Шаг сетки',
                              style: TextStyle(
                                  color: colors.text, fontSize: 12)),
                        ),
                        DropdownButton<double>(
                          value: settings.snapGridStep,
                          dropdownColor: colors.card,
                          style: TextStyle(color: colors.text, fontSize: 12),
                          underline: const SizedBox.shrink(),
                          items: steps
                              .map((v) => DropdownMenuItem<double>(
                                    value: v,
                                    child: Text('${v.round()} px'),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) settings.setSnapGridStep(v);
                          },
                        ),
                      ],
                    ),
                  ),
                Divider(height: 1, color: colors.cardBorder),
                _switchRow(
                  title: 'К краям карточек',
                  value: settings.snapToObjects,
                  onChanged: settings.setSnapToObjects,
                  colors: colors,
                ),
                if (settings.snapToObjects) ...[
                  Divider(height: 1, color: colors.cardBorder),
                  _switchRow(
                    title: 'К центрам карточек',
                    value: settings.snapToCenters,
                    onChanged: settings.setSnapToCenters,
                    colors: colors,
                  ),
                ],
                Divider(height: 1, color: colors.cardBorder),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text('Порог выравнивания',
                                style: TextStyle(
                                    color: colors.text, fontSize: 12)),
                          ),
                          Text(
                            '${settings.snapThreshold.round()} px',
                            style: TextStyle(
                                color: colors.textDim, fontSize: 11),
                          ),
                        ],
                      ),
                      Slider(
                        value: settings.snapThreshold.clamp(1, 16),
                        min: 1,
                        max: 16,
                        divisions: 15,
                        onChanged: (v) => settings.setSnapThreshold(v),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _switchRow({
    required String title,
    String? subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required VibeColors colors,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(color: colors.text, fontSize: 13)),
                if (subtitle != null)
                  Text(subtitle,
                      style:
                          TextStyle(color: colors.textDim, fontSize: 11)),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  // ============ Hotkeys ============

  Widget _hotkeysTab() {
    final settings = context.watch<SettingsStore>();
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _section('Хоткеи', colors),
        const SizedBox(height: 8),
        ...HotkeyAction.values.map((a) => _hotkeyRow(a, settings, colors)),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: settings.resetHotkeys,
            child: const Text('Сбросить хоткеи'),
          ),
        ),
      ],
    );
  }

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