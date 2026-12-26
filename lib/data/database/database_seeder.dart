import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/food.dart';
import '../../domain/entities/food_nutrition_state.dart';
import 'app_database.dart';

class DatabaseSeeder {
  const DatabaseSeeder(this._appDatabase);

  static const String _seedVersionMetaKey = 'seed_version';
  final AppDatabase _appDatabase;

  Future<void> ensureSeeded({String? jsonOverride}) async {
    final String rawJson =
        jsonOverride ?? await rootBundle.loadString(AppConstants.seedAssetPath);
    final Map<String, dynamic> decoded =
        jsonDecode(rawJson) as Map<String, dynamic>;
    final String targetVersion = decoded['seedVersion'] as String;

    final Database db = await _appDatabase.database;
    final List<Map<String, Object?>> existingMeta = await db.query(
      'app_meta',
      where: 'key = ?',
      whereArgs: <Object>[_seedVersionMetaKey],
      limit: 1,
    );

    if (existingMeta.isNotEmpty && existingMeta.first['value'] == targetVersion) {
      return;
    }

    final List<FoodCategory> categories =
        (decoded['categories'] as List<dynamic>)
            .map((dynamic e) => FoodCategory.fromJson(e as Map<String, dynamic>))
            .toList(growable: false);
    final List<Food> foods = (decoded['foods'] as List<dynamic>)
        .map((dynamic e) => Food.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);

    await db.transaction((Transaction txn) async {
      // Use in-place UPDATE + fallback INSERT instead of ConflictAlgorithm.replace.
      // SQLite INSERT OR REPLACE deletes the existing row first, which under
      // PRAGMA foreign_keys = ON would fail on categories or cascade-delete
      // user favorites and random_history on seed version upgrades.
      for (final FoodCategory category in categories) {
        final Map<String, Object?> row = category.toDbMap();
        final int updated = await txn.update(
          'categories',
          row,
          where: 'id = ?',
          whereArgs: <Object>[category.id],
        );
        if (updated == 0) {
          await txn.insert('categories', row);
        }
      }

      for (final Food food in foods) {
        final Map<String, Object?> row = food.toDbMap();
        final int updated = await txn.update(
          'foods',
          row,
          where: 'id = ?',
          whereArgs: <Object>[food.id],
        );
        if (updated == 0) {
          await txn.insert('foods', row);
        }
        await txn.delete(
          'food_nutrition_states',
          where: 'food_id = ?',
          whereArgs: <Object>[food.id],
        );
        for (final FoodNutritionState state in food.states) {
          await txn.insert(
            'food_nutrition_states',
            state.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }

      await txn.insert(
        'app_meta',
        <String, Object?>{
          'key': _seedVersionMetaKey,
          'value': targetVersion,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }
}
