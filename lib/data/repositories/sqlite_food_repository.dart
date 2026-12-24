import 'package:sqflite/sqflite.dart';

import '../../domain/entities/category.dart';
import '../../domain/entities/food.dart';
import '../../domain/entities/food_nutrition_state.dart';
import '../../domain/repositories/food_repository.dart';
import '../database/app_database.dart';

class SqliteFoodRepository implements FoodRepository {
  const SqliteFoodRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  @override
  Future<List<FoodCategory>> getCategories({
    bool? forRandomBar,
    bool? forLibraryBar,
  }) async {
    final Database db = await _appDatabase.database;
    final List<String> clauses = <String>[];
    final List<Object> args = <Object>[];

    if (forRandomBar != null) {
      clauses.add('show_in_random_bar = ?');
      args.add(forRandomBar ? 1 : 0);
    }
    if (forLibraryBar != null) {
      clauses.add('show_in_library_bar = ?');
      args.add(forLibraryBar ? 1 : 0);
    }

    final List<Map<String, Object?>> rows = await db.query(
      'categories',
      where: clauses.isEmpty ? null : clauses.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'sort_order ASC',
    );
    return rows.map(FoodCategory.fromMap).toList(growable: false);
  }

  @override
  Future<List<Food>> getApprovedFoods() async {
    final Database db = await _appDatabase.database;
    final List<Map<String, Object?>> foodRows = await db.query(
      'foods',
      where: 'review_status = ?',
      whereArgs: <Object>[ReviewStatus.approved.code],
      orderBy: 'primary_category_id ASC, name_zh ASC',
    );
    return _hydrateFoods(db, foodRows);
  }

  @override
  Future<Food?> getFoodById(String id) async {
    final Database db = await _appDatabase.database;
    final List<Map<String, Object?>> rows = await db.query(
      'foods',
      where: 'id = ?',
      whereArgs: <Object>[id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final List<Food> foods = await _hydrateFoods(db, rows);
    return foods.isEmpty ? null : foods.first;
  }

  @override
  Future<List<Food>> searchApprovedFoods({
    String query = '',
    FoodCategory? category,
  }) async {
    final Database db = await _appDatabase.database;
    final List<String> clauses = <String>['review_status = ?'];
    final List<Object> args = <Object>[ReviewStatus.approved.code];

    if (category != null && category.kind == CategoryKind.primary) {
      clauses.add('primary_category_id = ?');
      args.add(category.id);
    }

    final String trimmed = query.trim();
    if (trimmed.isNotEmpty) {
      final String pattern = '%$trimmed%';
      clauses.add(
        '(name_zh LIKE ? OR LOWER(name_en) LIKE LOWER(?) OR aliases_json LIKE ?)',
      );
      args.addAll(<Object>[pattern, pattern, pattern]);
    }

    final List<Map<String, Object?>> rows = await db.query(
      'foods',
      where: clauses.join(' AND '),
      whereArgs: args,
      orderBy: 'name_zh ASC',
    );
    List<Food> foods = await _hydrateFoods(db, rows);

    if (category != null && category.kind == CategoryKind.tagFilter) {
      foods = foods.where(category.matchesFood).toList(growable: false);
    }

    if (trimmed.isNotEmpty) {
      // Exact client-side check ensures JSON punctuation cannot create false alias matches.
      foods = foods
          .where((Food f) => f.matchesQuery(trimmed))
          .toList(growable: false);
    }

    return foods;
  }

  Future<List<Food>> _hydrateFoods(
    Database db,
    List<Map<String, Object?>> foodRows,
  ) async {
    if (foodRows.isEmpty) return const <Food>[];

    final List<String> foodIds = foodRows
        .map((Map<String, Object?> r) => r['id']! as String)
        .toList(growable: false);
    final String placeholders = List<String>.filled(
      foodIds.length,
      '?',
    ).join(',');

    final List<Map<String, Object?>> stateRows = await db.query(
      'food_nutrition_states',
      where: 'food_id IN ($placeholders)',
      whereArgs: foodIds,
    );

    final Map<String, List<FoodNutritionState>> statesByFoodId =
        <String, List<FoodNutritionState>>{};
    for (final Map<String, Object?> row in stateRows) {
      final FoodNutritionState state = FoodNutritionState.fromDbMap(row);
      statesByFoodId
          .putIfAbsent(state.foodId, () => <FoodNutritionState>[])
          .add(state);
    }

    return foodRows
        .map((Map<String, Object?> row) {
          final String id = row['id']! as String;
          final List<FoodNutritionState> states =
              statesByFoodId[id] ?? const <FoodNutritionState>[];
          return Food.fromDbMap(row, states);
        })
        .where((Food food) => food.states.isNotEmpty)
        .toList(growable: false);
  }
}
