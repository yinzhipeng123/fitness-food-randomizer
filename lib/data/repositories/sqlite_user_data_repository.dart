import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/random_history_entry.dart';
import '../../domain/repositories/user_data_repository.dart';
import '../database/app_database.dart';

class SqliteUserDataRepository implements UserDataRepository {
  const SqliteUserDataRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  @override
  Future<Set<String>> getFavoriteFoodIds() async {
    final Database db = await _appDatabase.database;
    final List<Map<String, Object?>> rows = await db.query(
      'favorites',
      columns: <String>['food_id'],
      orderBy: 'created_at DESC',
    );
    return rows
        .map((Map<String, Object?> row) => row['food_id']! as String)
        .toSet();
  }

  @override
  Future<void> addFavorite(String foodId) async {
    final Database db = await _appDatabase.database;
    await db.insert(
      'favorites',
      <String, Object?>{
        'food_id': foodId,
        'created_at': DateTime.now().toUtc().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> removeFavorite(String foodId) async {
    final Database db = await _appDatabase.database;
    await db.delete(
      'favorites',
      where: 'food_id = ?',
      whereArgs: <Object>[foodId],
    );
  }

  @override
  Future<List<RandomHistoryEntry>> getRecentHistory({
    int limit = AppConstants.maxRandomHistoryLength,
  }) async {
    final Database db = await _appDatabase.database;
    final List<Map<String, Object?>> rows = await db.query(
      'random_history',
      orderBy: 'drawn_at DESC, id DESC',
      limit: limit,
    );
    return rows.map(RandomHistoryEntry.fromDbMap).toList(growable: false);
  }

  @override
  Future<void> recordRandomDraw({
    required String foodId,
    String? categoryFilterId,
  }) async {
    final Database db = await _appDatabase.database;
    await db.transaction((Transaction txn) async {
      await txn.insert('random_history', <String, Object?>{
        'food_id': foodId,
        'category_filter_id': categoryFilterId,
        'drawn_at': DateTime.now().toUtc().millisecondsSinceEpoch,
      });

      // Keep only the latest 20 entries locally.
      await txn.rawDelete(
        '''
        DELETE FROM random_history
        WHERE id NOT IN (
          SELECT id FROM random_history
          ORDER BY drawn_at DESC, id DESC
          LIMIT ?
        )
        ''',
        <Object>[AppConstants.maxRandomHistoryLength],
      );
    });
  }

  @override
  Future<void> clearAllUserData() async {
    final Database db = await _appDatabase.database;
    await db.transaction((Transaction txn) async {
      await txn.delete('favorites');
      await txn.delete('random_history');
    });
  }
}
