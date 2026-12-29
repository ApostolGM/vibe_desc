import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../shared/theme.dart';
import '../../shared/window_controls.dart';
import '../canvas/canvas_widget.dart';
import '../cards/card_search_dialog.dart';
import '../settings/hotkey.dart';
import '../settings/settings_dialog.dart';
import '../settings/settings_store.dart';
import '../toolbar/primary_types_bar.dart';
import '../toolbar/toolbar_widget.dart';
import 'workspace_store.dart';

class WorkspaceScreen extends StatelessWidget {
  const WorkspaceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsStore>();
    final bindings = <ShortcutActivator, VoidCallback>{};
    for (final a in HotkeyAction.values) {
      final act = settings.bindingFor(a).toActivator();
      if (act != null) {
        bindings[act] = () => _handle(context, a);
      }
    }

    return Scaffold(
      body: Focus(
        autofocus: true,
        onKeyEvent: (node, event) {
          if (event is! KeyDownEvent) return KeyEventResult.ignored;
          if (Navigator.of(context).canPop()) {
            return KeyEventResult.ignored;
          }
          for (final entry in bindings.entries) {
            if (entry.key.accepts(event, HardwareKeyboard.instance)) {
              entry.value();
              return KeyEventResult.handled;
            }
          }
          return KeyEventResult.ignored;
        },
        child: const Stack(
          children: [
            CanvasWidget(),
            Positioned(
              left: 0,
              right: 0,
              bottom: 20,
              child: _BottomBarArea(),
            ),
          ],
        ),
      ),
    );
  }

  static void _handle(BuildContext context, HotkeyAction a) {
    final store = context.read<WorkspaceStore>();
    final settings = context.read<SettingsStore>();
    switch (a) {
      case HotkeyAction.newCard:
        store.createCard();
        break;
      case HotkeyAction.newWorkspace:
        store.createWorkspace();
        break;
      case HotkeyAction.linkMode:
        store.toggleLinkMode();
        break;
      case HotkeyAction.settings:
        if (store.linkMode) {
          store.toggleLinkMode();
        } else {
          showDialog(
            context: context,
            builder: (_) => const SettingsDialog(),
          );
        }
        break;
      case HotkeyAction.snapToggle:
        settings.setSnapEnabled(!settings.snapEnabled);
        break;
      case HotkeyAction.group:
        store.groupSelected();
        break;
      case HotkeyAction.ungroup:
        store.ungroupSelected();
        break;
      case HotkeyAction.deleteSelection:
        store.deleteSelected();
        break;
      case HotkeyAction.clearCanvas:
        _confirmClear(context);
        break;
      case HotkeyAction.toggleFullscreen:
        toggleFullscreen();
        break;
      case HotkeyAction.search:
        showCardSearch(context);
        break;
    }
  }

  static void _confirmClear(BuildContext context) {
    final colors = context.colors;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.card,
        title: Text('Очистить холст?',
            style: TextStyle(color: colors.text, fontSize: 16)),
        content: Text(
          'Все карточки и связи в текущем пространстве будут удалены.',
          style: TextStyle(color: colors.text),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Отмена', style: TextStyle(color: colors.textDim)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<WorkspaceStore>().clearCanvas();
            },
            child: Text('Очистить', style: TextStyle(color: colors.accent)),
          ),
        ],
      ),
    );
  }
}

class _BottomBarArea extends StatelessWidget {
  const _BottomBarArea();

  @override
  Widget build(BuildContext context) {
    final hasPrimary = context.select<WorkspaceStore, bool>(
      (s) => s.cardTypes.any((t) => t.isMain),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasPrimary) ...[
          const PrimaryTypesBar(),
          const SizedBox(height: 8),
        ],
        const Center(child: ToolbarWidget()),
      ],
    );
  }
}