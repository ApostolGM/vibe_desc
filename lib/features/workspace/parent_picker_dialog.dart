import 'package:material_ui/material_ui.dart';
import '../../shared/theme.dart';
import '../cards/card_model.dart';
import 'workspace_store.dart';

/// Возвращает:
/// - `null` — отмена
/// - `''` — «Без родителя»
/// - `id` — выбранная родительская карточка
Future<String?> showParentPicker(
  BuildContext context,
  CardModel card,
  WorkspaceStore store,
) async {
  final all = await store.loadAllCardsForPicker();
  if (!context.mounted) return null;
  final forbidden = {card.id, ...store.descendantsOf(card.id)};
  final candidates = all.where((c) => !forbidden.contains(c.id)).toList();

  return showDialog<String>(
    context: context,
    builder: (ctx) => _ParentPickerDialog(
      candidates: candidates,
      currentParentId: card.parentId,
    ),
  );
}

class _ParentPickerDialog extends StatefulWidget {
  final List<CardModel> candidates;
  final String? currentParentId;

  const _ParentPickerDialog({
    required this.candidates,
    required this.currentParentId,
  });

  @override
  State<_ParentPickerDialog> createState() => _ParentPickerDialogState();
}

class _ParentPickerDialogState extends State<_ParentPickerDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.candidates
        : widget.candidates
            .where((c) => c.text.toLowerCase().contains(q))
            .toList();

    return Dialog(
      backgroundColor: colors.card,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Выбрать родителя',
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
              child: TextField(
                autofocus: true,
                style: TextStyle(color: colors.text, fontSize: 13),
                cursorColor: colors.accent,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Поиск…',
                  hintStyle: TextStyle(color: colors.textDim, fontSize: 13),
                  prefixIcon: Icon(Icons.search, size: 18, color: colors.textDim),
                  filled: true,
                  fillColor: colors.bg,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: colors.cardBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: colors.cardBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: colors.accent),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  _tile(
                    context,
                    label: 'Без родителя',
                    selected: widget.currentParentId == null,
                    onTap: () => Navigator.of(context).pop(''),
                    icon: Icons.folder_off_outlined,
                  ),
                  const Divider(height: 12),
                  ...filtered.map((c) => _tile(
                        context,
                        label: c.text.isEmpty ? '(без текста)' : c.text,
                        selected: widget.currentParentId == c.id,
                        onTap: () => Navigator.of(context).pop(c.id),
                        icon: Icons.folder_outlined,
                      )),
                  if (filtered.isEmpty && q.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'Ничего не найдено',
                          style: TextStyle(color: colors.textDim),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
    required IconData icon,
  }) {
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? colors.accent.withValues(alpha: 0.15) : null,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: selected ? colors.accent : colors.textDim),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? colors.accent : colors.text,
                  fontSize: 13,
                ),
              ),
            ),
            if (selected)
              Icon(Icons.check, size: 16, color: colors.accent),
          ],
        ),
      ),
    );
  }
}