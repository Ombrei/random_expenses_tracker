import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/tag.dart';
import '../database/app_database.dart';
import '../database/db_constants.dart';

/// Persists transaction tags.
class TagRepository {
  TagRepository({required this._appDatabase});

  final AppDatabase _appDatabase;
  static const Uuid _uuid = Uuid();

  Future<List<Tag>> getTags() async {
    final db = await _appDatabase.database;
    final rows = await db.query(DbTables.tags, orderBy: 'LOWER(name) ASC');
    return rows.map(_fromRow).toList();
  }

  Future<void> upsert(Tag tag) async {
    final db = await _appDatabase.database;
    await db.insert(DbTables.tags, <String, Object?>{
      'id': tag.id,
      'name': tag.name.trim(),
      'color_value': tag.colorValue,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Tag> findOrCreateByName(
    String name, {
    int defaultColorValue = 0xFF00838F,
  }) async {
    final clean = name.trim();
    final tags = await getTags();
    for (final tag in tags) {
      if (tag.name.toLowerCase() == clean.toLowerCase()) {
        return tag;
      }
    }
    final created = Tag(
      id: 'tag_${_uuid.v4()}',
      name: clean,
      colorValue: defaultColorValue,
    );
    await upsert(created);
    return created;
  }

  Future<void> delete(String id) async {
    final db = await _appDatabase.database;
    await db.delete(DbTables.tags, where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Tag _fromRow(Map<String, Object?> row) {
    return Tag(
      id: row['id']! as String,
      name: row['name']! as String,
      colorValue: (row['color_value']! as num).toInt(),
    );
  }
}
