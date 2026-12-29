import 'package:material_ui/material_ui.dart';
import '../../shared/theme.dart';
import '../workspace/workspace_store.dart';
import 'card_icon.dart';
import 'card_model.dart';
import 'package:provider/provider.dart';


Future<void> showCardSearch(BuildContext context) async {
  final store = context.read<WorkspaceStore>();
  final all = await store.loadAllCardsForPicker();
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (_) => _CardSearchDialog(cards: all, store: store),
  );
}

class _CardSearchDialog extends StatefulWidget {
  final List<CardModel> cards;
  final WorkspaceStore store;
  const _CardSearchDialog({required this.cards, required this.store});

  @override
  State<_CardSearchDialog> createState() => _CardSearchDialogState();
}

class _CardSearchDialogState extends State<_CardSearchDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final q = _query.trim().toLowerCase();
    final matches = q.isEmpty
        ? widget.cards
        : widget.cards
            .where((c) =>
                c.text.toLowerCase().contains(q))
            .toList();
    final sorted = [...matches]
      ..sort((a, b) {
        if (q.isEmpty) return 0;
        final ai = a.text.toLowerCase().indexOf(q);
        final bi = b.text.toLowerCase().indexOf(q);
        return ai.compareTo(bi);
      });

    return Dialog(
      backgroundColor: colors.card,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Поиск карточек',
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
                style: TextStyle(color: colors.text, fontSize: 14),
                cursorColor: colors.accent,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Введите текст…',
                  hintStyle: TextStyle(color: colors.textDim, fontSize: 14),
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
              child: sorted.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Ничего не найдено',
                        style: TextStyle(color: colors.textDim),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      itemCount: sorted.length,
                      itemBuilder: (_, i) {
                        final c = sorted[i];
                        final type = widget.store.typeFor(c.typeId);
                        return InkWell(
                          onTap: () {
                            final center = Offset(
                              c.x + c.width / 2,
                              c.y + c.height / 2,
                            );
                            widget.store.centerCameraOn(center);
                            widget.store.selectOnly(c.id);
                            Navigator.of(context).pop();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 8),
                            child: Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: type != null
                                        ? Color(type.accentColor)
                                        : colors.accent,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Center(
                                    child: CardIcon(
                                      iconRef: type?.iconRef ?? 'mat:description',
                                      size: 16,
                                      color: Colors.white,
                                      tintable: type?.tintable ?? true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    c.text.isEmpty ? '(без текста)' : c.text,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        color: colors.text, fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}