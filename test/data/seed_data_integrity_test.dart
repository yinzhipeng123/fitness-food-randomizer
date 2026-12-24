import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:what_to_eat_today/core/constants/app_constants.dart';
import 'package:what_to_eat_today/domain/entities/category.dart';
import 'package:what_to_eat_today/domain/entities/food.dart';
import 'package:what_to_eat_today/domain/entities/food_nutrition_state.dart';

void main() {
  group('Verified starter seed dataset (assets/data/foods_v1.json)', () {
    late List<FoodCategory> categories;
    late List<Food> foods;

    setUpAll(() {
      final File file = File(AppConstants.seedAssetPath);
      expect(file.existsSync(), isTrue);
      final Map<String, dynamic> decoded =
          jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      categories = (decoded['categories'] as List<dynamic>)
          .map((dynamic e) => FoodCategory.fromJson(e as Map<String, dynamic>))
          .toList(growable: false);
      foods = (decoded['foods'] as List<dynamic>)
          .map((dynamic e) => Food.fromJson(e as Map<String, dynamic>))
          .toList(growable: false);
    });

    test('contains 20 unique approved foods with valid primary categories', () {
      expect(foods.length, 20);

      final Set<String> primaryCategoryIds = categories
          .where((FoodCategory c) => c.kind == CategoryKind.primary)
          .map((FoodCategory c) => c.id)
          .toSet();

      final Set<String> seenIds = <String>{};
      final Set<String> seenNames = <String>{};

      for (final Food food in foods) {
        expect(seenIds.add(food.id), isTrue, reason: 'Duplicate ID: ${food.id}');
        expect(
          seenNames.add(food.nameZh),
          isTrue,
          reason: 'Duplicate Chinese name: ${food.nameZh}',
        );
        expect(food.isApproved, isTrue);
        expect(primaryCategoryIds, contains(food.primaryCategoryId));
        expect(food.states, isNotEmpty);
        expect(
          food.states.any((FoodNutritionState s) => s.stateCode == food.defaultStateCode),
          isTrue,
          reason: '${food.id} missing default state ${food.defaultStateCode}',
        );
      }
    });

    test('has scientifically sound numeric bounds and zero prohibited health claims', () {
      for (final Food food in foods) {
        expect(food.dataSource.trim(), isNotEmpty);
        expect(food.dataVersion.trim(), isNotEmpty);
        expect(food.lastVerifiedDate, matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
        expect(food.imageLicense.trim(), isNotEmpty);
        expect(
          File(food.imagePath).existsSync(),
          isTrue,
          reason: 'Missing image asset for ${food.id}: ${food.imagePath}',
        );

        final String allCopy = [
          food.oneLineBenefit,
          food.whyRecommended,
          food.bodyBenefits,
          food.fitnessValue,
          food.eatingSuggestions,
          food.precautions,
        ].join(' ');

        for (final String banned in AppConstants.prohibitedHealthClaims) {
          expect(
            allCopy.contains(banned),
            isFalse,
            reason: '${food.id} contains prohibited claim: $banned',
          );
        }

        for (final FoodNutritionState st in food.states) {
          expect(st.yieldFromBase, greaterThan(0));
          expect(st.typicalServingMinG, greaterThan(0));
          expect(st.typicalServingMaxG, greaterThanOrEqualTo(st.typicalServingMinG));
          if (st.energyKcal != null) {
            expect(st.energyKcal!, inInclusiveRange(0, 950));
          }
          if (st.proteinG != null) {
            expect(st.proteinG!, inInclusiveRange(0, 100));
          }
          if (st.fatG != null) {
            expect(st.fatG!, inInclusiveRange(0, 100));
          }
          if (st.carbsG != null) {
            expect(st.carbsG!, inInclusiveRange(0, 100));
          }
          if (st.fiberG != null) {
            expect(st.fiberG!, inInclusiveRange(0, 100));
          }
        }
      }
    });
  });
}
