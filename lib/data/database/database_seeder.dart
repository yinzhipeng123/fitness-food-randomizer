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
      final Batch batch = txn.batch();

      for (final FoodCategory category in categories) {
        batch.insert(
          'categories',
          category.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      for (final Food food in foods) {
        batch.insert(
          'foods',
          food.toDbMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        batch.delete(
          'food_nutrition_states',
          where: 'food_id = ?',
          whereArgs: <Object>[food.id],
        );
        for (final FoodNutritionState state in food.states) {
          batch.insert(
            'food_nutrition_states',
            state.toDbMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }

      batch.insert(
        'app_meta',
        <String, Object?>{
          'key': _seedVersionMetaKey,
          'value': targetVersion,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      await batch.commit(noResult: true);
    });
  }
}
