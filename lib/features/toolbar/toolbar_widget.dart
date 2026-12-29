import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../shared/theme.dart';
import '../../shared/window_controls.dart';
import '../settings/hotkey.dart';
import '../settings/settings_dialog.dart';
import '../settings/settings_store.dart';
import '../workspace/workspace_store.dart';

class ToolbarWidget extends StatelessWidget {
  const ToolbarWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<WorkspaceStore>();
    final settings = context.watch<SettingsStore>();
    final colors = context.colors;
    final selected = store.selectedIds;
    final ws = store.activeWorkspace;
    final anyWithParent = ws != null &&
        store.visibleCards.any(
            (c) => selected.contains(c.id) && c.parentId != null);

    String tip(HotkeyAction a, String label) =>
        '$label (${settings.bindingFor(a).label})';

    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.cardBorder),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _WorkspaceSelector(store: store),
          _divider(colors),
          _icon(
            Icons.link,
            store.linkMode ? colors.accent : colors.text,
            tip(HotkeyAction.linkMode, 'Линк-мод'),
            store.toggleLinkMode,
          ),
          _icon(Icons.add, colors.text,
              tip(HotkeyAction.newCard, 'Новая карточка'), store.createCard),
          _icon(Icons.add_box_outlined, colors.text,
              tip(HotkeyAction.newWorkspace, 'Новое пространство'),
              store.createWorkspace),
          if (selected.length >= 2) ...[
            _divider(colors),
            _icon(Icons.account_tree_outlined, colors.text,
                tip(HotkeyAction.group, 'Сгруппировать'), store.groupSelected),
          ],
          if (anyWithParent)
            _icon(Icons.link_off, colors.text,
                tip(HotkeyAction.ungroup, 'Разгруппировать'),
                store.ungroupSelected),
          if (selected.isNotEmpty)
            _icon(Icons.delete_outline, colors.text,
                tip(HotkeyAction.deleteSelection, 'Удалить'),
                store.deleteSelected),
          _divider(colors),
          _icon(Icons.fullscreen, colors.text,
              tip(HotkeyAction.toggleFullscreen, 'Полноэкранный режим'),
              () => toggleFullscreen()),
          _icon(
            Icons.settings_outlined,
            colors.text,
            tip(HotkeyAction.settings, 'Настройки'),
            () => showDialog(
              context: context,
              builder: (_) => const SettingsDialog(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider(VibeColors colors) => Container(
        width: 1,
        height: 24,
        color: colors.cardBorder,
        margin: const EdgeInsets.symmetric(horizontal: 4),
      );

  Widget _icon(
          IconData icon, Color color, String tooltip, VoidCallback onPressed) =>
      IconButton(
        icon: Icon(icon, color: color),
        tooltip: tooltip,
        onPressed: onPressed,
      );
}

class _WorkspaceSelector extends StatelessWidget {
  final WorkspaceStore store;
  const _WorkspaceSelector({required this.store});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final active = store.activeWorkspace;
    return PopupMenuButton<String>(
      tooltip: 'Переключить пространство',
      color: colors.card,
      onSelected: store.selectWorkspace,
      itemBuilder: (_) => store.workspaces
          .map((w) => PopupMenuItem<String>(
                value: w.id,
                child: Row(
                  children: [
                    Icon(
                      w.id == store.activeId
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      size: 16,
                      color: w.id == store.activeId
                          ? colors.accent
                          : colors.textDim,
                    ),
                    const SizedBox(width: 8),
                    Text(w.name, style: TextStyle(color: colors.text)),
                  ],
                ),
              ))
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.layers_outlined, size: 16, color: colors.textDim),
            const SizedBox(width: 6),
            Text(
              active?.name ?? '—',
              style: TextStyle(color: colors.text, fontSize: 13),
            ),
            Icon(Icons.arrow_drop_down, size: 18, color: colors.textDim),
          ],
        ),
      ),
    );
  }
}