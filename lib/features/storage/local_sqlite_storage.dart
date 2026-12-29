import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../cards/card_model.dart';
import '../cards/card_status.dart';
import '../cards/card_type_model.dart';
import '../links/link_model.dart';
import '../workspace/workspace_model.dart';
import 'storage.dart';

class LocalSqliteStorage implements Storage {
  final Directory? baseDir;

  LocalSqliteStorage({this.baseDir});

  Database? _db;

  Future<Database> _open() async {
    if (_db != null) return _db!;
    sqfliteFfiInit();
    final root = baseDir ?? Directory.current;
    final dir =
        Directory(p.join(root.path, 'data'));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final path = p.join(dir.path, 'vibe_desc.db');
    _db = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 3,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE workspaces (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              camera_x REAL NOT NULL DEFAULT 0,
              camera_y REAL NOT NULL DEFAULT 0,
              camera_zoom REAL NOT NULL DEFAULT 1,
              sort_order INTEGER NOT NULL DEFAULT 0,
              theme_id TEXT
            )
          ''');
          await db.execute('''
            CREATE TABLE cards (
              id TEXT PRIMARY KEY,
              workspace_id TEXT NOT NULL,
              x REAL NOT NULL,
              y REAL NOT NULL,
              width REAL NOT NULL,
              height REAL NOT NULL,
              text TEXT NOT NULL DEFAULT '',
              parent_id TEXT,
              collapsed INTEGER NOT NULL DEFAULT 0,
              type_id TEXT,
              status INTEGER
            )
          ''');
          await db.execute('CREATE INDEX idx_cards_ws ON cards(workspace_id)');
          await db.execute('''
            CREATE TABLE links (
              id TEXT PRIMARY KEY,
              workspace_id TEXT NOT NULL,
              from_id TEXT NOT NULL,
              to_id TEXT NOT NULL
            )
          ''');
          await db.execute('CREATE INDEX idx_links_ws ON links(workspace_id)');
          await db.execute('''
            CREATE TABLE app_state (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE card_types (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              icon_ref TEXT NOT NULL,
              accent_color INTEGER NOT NULL,
              bg_color INTEGER NOT NULL,
              text_color INTEGER NOT NULL,
              tintable INTEGER NOT NULL DEFAULT 1,
              sort_order INTEGER NOT NULL DEFAULT 0,
              is_main INTEGER NOT NULL DEFAULT 0
            )
          ''');
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute('ALTER TABLE workspaces ADD COLUMN theme_id TEXT');
            await db.execute('ALTER TABLE cards ADD COLUMN type_id TEXT');
            await db.execute('ALTER TABLE cards ADD COLUMN status INTEGER');
            await db.execute('''
              CREATE TABLE card_types (
                id TEXT PRIMARY KEY,
                name TEXT NOT NULL,
                icon_ref TEXT NOT NULL,
                accent_color INTEGER NOT NULL,
                bg_color INTEGER NOT NULL,
                text_color INTEGER NOT NULL,
                tintable INTEGER NOT NULL DEFAULT 1,
                sort_order INTEGER NOT NULL DEFAULT 0
              )
            ''');
          }
          if (oldVersion < 3) {
            await db.execute(
                'ALTER TABLE card_types ADD COLUMN is_main INTEGER NOT NULL DEFAULT 0');
          }
        },
      ),
    );
    return _db!;
  }

  @override
  Future<void> init() async {
    await _open();
    await _migrateJsonIfNeeded();
  }

  Future<void> _migrateJsonIfNeeded() async {
    final db = await _open();
    final rows = await db.rawQuery('SELECT COUNT(*) FROM workspaces');
    final count = rows.isEmpty ? 0 : (rows.first.values.first as num).toInt();
    if (count > 0) return;
    final root = baseDir ?? Directory.current;
    final jsonFile = File(
      '${root.path}${Platform.pathSeparator}data${Platform.pathSeparator}workspaces.json',
    );
    if (!jsonFile.existsSync()) return;
    try {
      final data =
          jsonDecode(jsonFile.readAsStringSync()) as Map<String, dynamic>;
      final workspaces = (data['workspaces'] as List?) ?? [];
      final activeId = data['activeId'] as String?;
      final batch = db.batch();
      var order = 0;
      for (final w in workspaces) {
        final ws = WorkspaceModel.fromJson(w as Map<String, dynamic>);
        batch.insert('workspaces', {
          'id': ws.id,
          'name': ws.name,
          'camera_x': ws.cameraOffset.dx,
          'camera_y': ws.cameraOffset.dy,
          'camera_zoom': ws.cameraZoom,
          'sort_order': order++,
          'theme_id': ws.themeId,
        });
        for (final c in ws.cards) {
          batch.insert('cards', {
            'id': c.id,
            'workspace_id': ws.id,
            'x': c.x,
            'y': c.y,
            'width': c.width,
            'height': c.height,
            'text': c.text,
            'parent_id': c.parentId,
            'collapsed': c.collapsed ? 1 : 0,
            'type_id': c.typeId,
            'status': c.status?.index,
          });
        }
        for (final l in ws.links) {
          batch.insert('links', {
            'id': l.id,
            'workspace_id': ws.id,
            'from_id': l.fromId,
            'to_id': l.toId,
          });
        }
      }
      if (activeId != null) {
        batch.insert(
            'app_state', {'key': 'activeWorkspaceId', 'value': activeId});
      }
      await batch.commit(noResult: true);
      jsonFile.renameSync('${jsonFile.path}.bak');
    } catch (_) {}
  }

  @override
  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  @override
  Future<List<WorkspaceModel>> loadWorkspaces() async {
    final db = await _open();
    final rows = await db.query('workspaces', orderBy: 'sort_order ASC');
    return rows
        .map((r) => WorkspaceModel(
              id: r['id'] as String,
              name: r['name'] as String,
              cameraOffset: Offset(
                (r['camera_x'] as num).toDouble(),
                (r['camera_y'] as num).toDouble(),
              ),
              cameraZoom: (r['camera_zoom'] as num).toDouble(),
              themeId: r['theme_id'] as String?,
            ))
        .toList();
  }

  @override
  Future<void> saveWorkspace(WorkspaceModel ws) async {
    final db = await _open();
    await db.insert(
      'workspaces',
      {
        'id': ws.id,
        'name': ws.name,
        'camera_x': ws.cameraOffset.dx,
        'camera_y': ws.cameraOffset.dy,
        'camera_zoom': ws.cameraZoom,
        'theme_id': ws.themeId,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteWorkspace(String id) async {
    final db = await _open();
    await db.delete('workspaces', where: 'id = ?', whereArgs: [id]);
    await db.delete('cards', where: 'workspace_id = ?', whereArgs: [id]);
    await db.delete('links', where: 'workspace_id = ?', whereArgs: [id]);
  }

  @override
  Future<String?> getActiveWorkspaceId() async {
    final db = await _open();
    final rows = await db.query('app_state',
        where: 'key = ?', whereArgs: ['activeWorkspaceId']);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String;
  }

  @override
  Future<void> setActiveWorkspaceId(String id) async {
    final db = await _open();
    await db.insert(
      'app_state',
      {'key': 'activeWorkspaceId', 'value': id},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  CardModel _cardFromRow(Map<String, dynamic> r) => CardModel(
        id: r['id'] as String,
        x: (r['x'] as num).toDouble(),
        y: (r['y'] as num).toDouble(),
        width: (r['width'] as num).toDouble(),
        height: (r['height'] as num).toDouble(),
        text: r['text'] as String? ?? '',
        parentId: r['parent_id'] as String?,
        collapsed: (r['collapsed'] as int? ?? 0) == 1,
        typeId: r['type_id'] as String?,
        status: r['status'] == null
            ? null
            : CardStatus.values[((r['status'] as num).toInt()).clamp(0, 2)],
      );

  CardTypeModel _cardTypeFromRow(Map<String, dynamic> r) => CardTypeModel(
        id: r['id'] as String,
        name: r['name'] as String,
        iconRef: r['icon_ref'] as String,
        accentColor: (r['accent_color'] as num).toInt(),
        bgColor: (r['bg_color'] as num).toInt(),
        textColor: (r['text_color'] as num).toInt(),
        tintable: (r['tintable'] as int? ?? 1) == 1,
        sortOrder: (r['sort_order'] as num?)?.toInt() ?? 0,
        isMain: (r['is_main'] as int? ?? 0) == 1,
      );

  @override
  Future<List<CardModel>> loadCards(String workspaceId,
      {Rect? worldRect, int? limit}) async {
    final db = await _open();
    var where = 'workspace_id = ?';
    final args = <Object?>[workspaceId];

    if (worldRect != null) {
      where +=
          ' AND (x + width) >= ? AND x <= ? AND (y + height) >= ? AND y <= ?';
      final cx = worldRect.center.dx;
      final cy = worldRect.center.dy;
      args.addAll([
        worldRect.left,
        worldRect.right,
        worldRect.top,
        worldRect.bottom,
        cx,
        cx,
        cy,
        cy,
        limit ?? 100000,
      ]);
      final rows = await db.rawQuery(
        'SELECT * FROM cards WHERE $where '
        'ORDER BY ((x + width / 2 - ?) * (x + width / 2 - ?) + '
        '(y + height / 2 - ?) * (y + height / 2 - ?)) ASC LIMIT ?',
        args,
      );
      return rows.map(_cardFromRow).toList();
    }

    final rows = await db.query(
      'cards',
      where: where,
      whereArgs: args,
      limit: limit,
    );
    return rows.map(_cardFromRow).toList();
  }

  @override
  Future<List<CardModel>> loadCardAncestors(
      String workspaceId, Iterable<String> ids) async {
    final db = await _open();
    final result = <String, CardModel>{};
    final seen = <String>{};
    final queue = List<String>.from(ids);
    while (queue.isNotEmpty) {
      final id = queue.removeLast();
      if (seen.contains(id)) continue;
      seen.add(id);
      final rows = await db.query('cards',
          where: 'workspace_id = ? AND id = ?', whereArgs: [workspaceId, id]);
      if (rows.isEmpty) continue;
      final c = _cardFromRow(rows.first);
      result[c.id] = c;
      if (c.parentId != null) queue.add(c.parentId!);
    }
    return result.values.toList();
  }

  @override
  Future<int> countDescendants(String workspaceId, String cardId) async {
    final db = await _open();
    final rows = await db.rawQuery('''
      WITH RECURSIVE tree(id) AS (
        SELECT id FROM cards WHERE workspace_id = ? AND parent_id = ?
        UNION
        SELECT c.id FROM cards c JOIN tree t ON c.parent_id = t.id
          WHERE c.workspace_id = ?
      )
      SELECT COUNT(*) as cnt FROM tree
    ''', [workspaceId, cardId, workspaceId]);
    return (rows.first['cnt'] as int?) ?? 0;
  }

  @override
  Future<void> translateDescendants(
      String workspaceId, String cardId, double dx, double dy) async {
    if (dx == 0 && dy == 0) return;
    final db = await _open();
    await db.rawUpdate('''
      WITH RECURSIVE tree(id) AS (
        SELECT id FROM cards WHERE workspace_id = ? AND parent_id = ?
        UNION ALL
        SELECT c.id FROM cards c JOIN tree t ON c.parent_id = t.id
          WHERE c.workspace_id = ?
      )
      UPDATE cards
      SET x = x + ?, y = y + ?
      WHERE workspace_id = ? AND id IN (SELECT id FROM tree)
    ''', [workspaceId, cardId, workspaceId, dx, dy, workspaceId]);
  }

  @override
  Future<void> saveCard(String workspaceId, CardModel card) async {
    final db = await _open();
    await db.insert(
      'cards',
      {
        'id': card.id,
        'workspace_id': workspaceId,
        'x': card.x,
        'y': card.y,
        'width': card.width,
        'height': card.height,
        'text': card.text,
        'parent_id': card.parentId,
        'collapsed': card.collapsed ? 1 : 0,
        'type_id': card.typeId,
        'status': card.status?.index,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteCards(String workspaceId, Set<String> ids) async {
    if (ids.isEmpty) return;
    final db = await _open();
    final ph = List.filled(ids.length, '?').join(',');
    final batch = db.batch();
    batch.delete('cards',
        where: 'workspace_id = ? AND id IN ($ph)',
        whereArgs: [workspaceId, ...ids]);
    batch.delete('links',
        where: 'workspace_id = ? AND (from_id IN ($ph) OR to_id IN ($ph))',
        whereArgs: [workspaceId, ...ids, ...ids]);
    batch.update('cards', {'parent_id': null},
        where: 'workspace_id = ? AND parent_id IN ($ph)',
        whereArgs: [workspaceId, ...ids]);
    await batch.commit(noResult: true);
  }

  @override
  Future<List<CardModel>> loadAllCards(String workspaceId) =>
      loadCards(workspaceId);

  @override
  Future<void> clearWorkspace(String workspaceId) async {
    final db = await _open();
    final batch = db.batch();
    batch.delete('cards', where: 'workspace_id = ?', whereArgs: [workspaceId]);
    batch.delete('links', where: 'workspace_id = ?', whereArgs: [workspaceId]);
    await batch.commit(noResult: true);
  }

  @override
  Future<List<LinkModel>> loadLinks(String workspaceId) async {
    final db = await _open();
    final rows = await db.query('links',
        where: 'workspace_id = ?', whereArgs: [workspaceId]);
    return rows
        .map((r) => LinkModel(
              id: r['id'] as String,
              fromId: r['from_id'] as String,
              toId: r['to_id'] as String,
            ))
        .toList();
  }

  @override
  Future<void> saveLink(String workspaceId, LinkModel link) async {
    final db = await _open();
    await db.insert(
      'links',
      {
        'id': link.id,
        'workspace_id': workspaceId,
        'from_id': link.fromId,
        'to_id': link.toId,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteLink(String workspaceId, String linkId) async {
    final db = await _open();
    await db.delete('links',
        where: 'workspace_id = ? AND id = ?', whereArgs: [workspaceId, linkId]);
  }

  @override
  Future<List<CardTypeModel>> loadCardTypes() async {
    final db = await _open();
    final rows = await db.query('card_types', orderBy: 'sort_order ASC');
    return rows.map(_cardTypeFromRow).toList();
  }

  @override
  Future<void> saveCardType(CardTypeModel type) async {
    final db = await _open();
    await db.insert(
      'card_types',
      {
        'id': type.id,
        'name': type.name,
        'icon_ref': type.iconRef,
        'accent_color': type.accentColor,
        'bg_color': type.bgColor,
        'text_color': type.textColor,
        'tintable': type.tintable ? 1 : 0,
        'sort_order': type.sortOrder,
        'is_main': type.isMain ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteCardType(String id) async {
    final db = await _open();
    await db.delete('card_types', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<Map<String, String>> loadSettings() async {
    final db = await _open();
    final rows = await db.query('app_state');
    return {for (final r in rows) r['key'] as String: r['value'] as String};
  }

  @override
  Future<void> saveSetting(String key, String value) async {
    final db = await _open();
    await db.insert(
      'app_state',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}