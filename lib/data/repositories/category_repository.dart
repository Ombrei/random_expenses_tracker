import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/category.dart';
import '../database/app_database.dart';
import '../database/db_constants.dart';

/// Persists expense and income categories.
class CategoryRepository {
  CategoryRepository({required this._appDatabase});

  final AppDatabase _appDatabase;
  static const Uuid _uuid = Uuid();

  Future<List<Category>> getCategories({
    CategoryType? type,
    bool includeArchived = false,
  }) async {
    final db = await _appDatabase.database;
    final whereParts = <String>[];
    final args = <Object?>[];
    if (!includeArchived) {
      whereParts.add('is_archived = 0');
    }
    if (type != null) {
      whereParts.add('type = ?');
      args.add(type.storageKey);
    }

    final rows = await db.query(
      DbTables.categories,
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'sort_order ASC, name ASC',
    );
    return rows.map(_fromRow).toList();
  }

  Future<void> upsert(Category category) async {
    final db = await _appDatabase.database;
    await db.insert(
      DbTables.categories,
      _toRow(category),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> setArchived(String id, bool archived) async {
    final db = await _appDatabase.database;
    await db.update(
      DbTables.categories,
      <String, Object?>{'is_archived': archived ? 1 : 0},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<Category> findOrCreateByName({
    required String name,
    required CategoryType type,
  }) async {
    final trimmed = name.trim();
    final all = await getCategories(type: type, includeArchived: true);
    for (final existing in all) {
      if (existing.name.toLowerCase() == trimmed.toLowerCase()) {
        if (existing.isArchived) {
          await setArchived(existing.id, false);
          return existing.copyWith(isArchived: false);
        }
        return existing;
      }
    }

    final created = Category(
      id: 'cat_${_uuid.v4()}',
      name: trimmed.isEmpty ? 'Imported' : trimmed,
      type: type,
      iconCode: type == CategoryType.income
          ? Icons.attach_money_outlined.codePoint
          : Icons.category_outlined.codePoint,
      colorValue: type == CategoryType.income ? 0xFF2E7D32 : 0xFF546E7A,
      sortOrder: all.length,
    );
    await upsert(created);
    return created;
  }

  Category _fromRow(Map<String, Object?> row) {
    return Category(
      id: row['id']! as String,
      name: row['name']! as String,
      type: CategoryType.fromStorageKey(row['type']! as String),
      iconCode: (row['icon_code']! as num).toInt(),
      colorValue: (row['color_value']! as num).toInt(),
      isArchived: (row['is_archived']! as num).toInt() == 1,
      sortOrder: (row['sort_order']! as num).toInt(),
    );
  }

  Map<String, Object?> _toRow(Category category) {
    return <String, Object?>{
      'id': category.id,
      'name': category.name,
      'type': category.type.storageKey,
      'icon_code': category.iconCode,
      'color_value': category.colorValue,
      'is_archived': category.isArchived ? 1 : 0,
      'sort_order': category.sortOrder,
    };
  }
}
