import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:what_to_eat_today/domain/entities/category.dart';
import 'package:what_to_eat_today/domain/entities/food.dart';
import 'package:what_to_eat_today/domain/entities/food_nutrition_state.dart';
import 'package:what_to_eat_today/domain/entities/random_history_entry.dart';
import 'package:what_to_eat_today/domain/entities/user_profile.dart';
import 'package:what_to_eat_today/domain/services/food_randomizer.dart';

Food _makeFood({
  required String id,
  required String nameZh,
  required String primaryCategoryId,
  required PortionGroup portionGroup,
  List<String> tags = const <String>[],
  List<String> allergens = const <String>[],
  ReviewStatus reviewStatus = ReviewStatus.approved,
}) {
  return Food(
    id: id,
    nameZh: nameZh,
    nameEn: id,
    aliases: const <String>[],
    primaryCategoryId: primaryCategoryId,
    portionGroup: portionGroup,
    nutritionTags: tags,
    imagePath: 'assets/images/placeholder_food.webp',
    imageLicense: 'test',
    ediblePart: '可食部',
    defaultStateCode: 'raw',
    oneLineBenefit: '测试简介',
    keyVitamins: const <String>['维生素C'],
    keyMinerals: const <String>['钾'],
    featuredNutrients: const <String>['膳食纤维'],
    whyRecommended: '推荐理由',
    bodyBenefits: '身体好处',
    fitnessValue: '健身价值',
    eatingSuggestions: '清蒸',
    precautions: '适量',
    allergens: allergens,
    dataSource: 'USDA',
    dataVersion: 'v1.0.0',
    lastVerifiedDate: '2026-12-24',
    reviewStatus: reviewStatus,
    states: <FoodNutritionState>[
      FoodNutritionState(
        id: '${id}__raw',
        foodId: id,
        stateCode: 'raw',
        stateLabel: '生重',
        weightBasisLabel: '生重',
        yieldFromBase: 1.0,
        energyKcal: 100,
        proteinG: 20,
        fatG: 2,
        carbsG: 5,
        fiberG: 2,
        typicalServingMinG: 100,
        typicalServingMaxG: 200,
      ),
    ],
  );
}

void main() {
  final List<Food> sampleFoods = <Food>[
    _makeFood(
      id: 'chicken',
      nameZh: '鸡胸肉',
      primaryCategoryId: 'meat_poultry',
      portionGroup: PortionGroup.highProtein,
      tags: const <String>['high_protein', 'low_fat', 'muscle_friendly'],
    ),
    _makeFood(
      id: 'salmon',
      nameZh: '三文鱼',
      primaryCategoryId: 'seafood',
      portionGroup: PortionGroup.highProtein,
      tags: const <String>['high_protein', 'omega_3'],
      allergens: const <String>['fish'],
    ),
    _makeFood(
      id: 'broccoli',
      nameZh: '西兰花',
      primaryCategoryId: 'vegetable',
      portionGroup: PortionGroup.vegetable,
      tags: const <String>['high_fiber', 'low_energy_density'],
    ),
    _makeFood(
      id: 'spinach',
      nameZh: '菠菜',
      primaryCategoryId: 'vegetable',
      portionGroup: PortionGroup.vegetable,
      tags: const <String>['high_fiber', 'low_energy_density'],
    ),
    _makeFood(
      id: 'walnut',
      nameZh: '核桃仁',
      primaryCategoryId: 'nut_seed',
      portionGroup: PortionGroup.nutSeed,
      tags: const <String>['healthy_fat', 'omega_3'],
      allergens: const <String>['tree_nut'],
    ),
    _makeFood(
      id: 'draft_item',
      nameZh: '未审核食材',
      primaryCategoryId: 'vegetable',
      portionGroup: PortionGroup.vegetable,
      reviewStatus: ReviewStatus.draft,
    ),
  ];

  const FoodCategory vegCategory = FoodCategory(
    id: 'vegetable',
    name: '蔬菜与菌菇',
    shortName: '蔬菜',
    kind: CategoryKind.primary,
    sortOrder: 30,
  );

  const FoodCategory highProteinTagCategory = FoodCategory(
    id: 'high_protein',
    name: '高蛋白精选',
    shortName: '高蛋白',
    kind: CategoryKind.tagFilter,
    tagKey: 'high_protein',
    sortOrder: 10,
  );

  const FoodCategory emptyCategory = FoodCategory(
    id: 'other',
    name: '其他常见食材',
    shortName: '其他',
    kind: CategoryKind.primary,
    sortOrder: 100,
  );

  group('FoodRandomizer', () {
    test('respects primary category and tag-filter category strictly', () {
      final FoodRandomizer randomizer = FoodRandomizer(random: Random(42));
      const UserProfile profile = UserProfile();

      for (int i = 0; i < 30; i++) {
        final RandomDrawResult vegRes = randomizer.draw(
          allFoods: sampleFoods,
          profile: profile,
          recentHistory: const <RandomHistoryEntry>[],
          category: vegCategory,
        );
        expect(vegRes.isEmpty, isFalse);
        expect(vegRes.food!.primaryCategoryId, 'vegetable');
        expect(vegRes.food!.isApproved, isTrue);

        final RandomDrawResult hpRes = randomizer.draw(
          allFoods: sampleFoods,
          profile: profile,
          recentHistory: const <RandomHistoryEntry>[],
          category: highProteinTagCategory,
        );
        expect(hpRes.isEmpty, isFalse);
        expect(hpRes.food!.nutritionTags, contains('high_protein'));
      }
    });

    test('filters allergens, excluded foods, and non-approved items', () {
      final FoodRandomizer randomizer = FoodRandomizer(random: Random(7));
      const UserProfile profile = UserProfile(
        allergens: <String>['fish', 'tree_nut'],
        excludedFoodIds: <String>['spinach'],
      );

      for (int i = 0; i < 40; i++) {
        final RandomDrawResult res = randomizer.draw(
          allFoods: sampleFoods,
          profile: profile,
          recentHistory: const <RandomHistoryEntry>[],
        );
        expect(res.food, isNotNull);
        expect(res.food!.id, isNot('salmon'));
        expect(res.food!.id, isNot('walnut'));
        expect(res.food!.id, isNot('spinach'));
        expect(res.food!.id, isNot('draft_item'));
      }
    });

    test('never repeats consecutively when 2 or more eligible foods exist', () {
      final FoodRandomizer randomizer = FoodRandomizer(random: Random(123));
      const UserProfile profile = UserProfile();
      final List<RandomHistoryEntry> history = <RandomHistoryEntry>[];

      String? previousId;
      for (int i = 0; i < 50; i++) {
        final RandomDrawResult res = randomizer.draw(
          allFoods: sampleFoods,
          profile: profile,
          recentHistory: history,
          category: vegCategory,
          currentDisplayedFoodId: previousId,
        );
        expect(res.food, isNotNull);
        if (previousId != null) {
          expect(res.food!.id, isNot(previousId));
        }
        previousId = res.food!.id;
        history.insert(
          0,
          RandomHistoryEntry(foodId: res.food!.id, drawnAt: DateTime.now()),
        );
      }
    });

    test('handles empty category and fully filtered category without crashing', () {
      final FoodRandomizer randomizer = FoodRandomizer(random: Random(1));

      final RandomDrawResult emptyRes = randomizer.draw(
        allFoods: sampleFoods,
        profile: const UserProfile(),
        recentHistory: const <RandomHistoryEntry>[],
        category: emptyCategory,
      );
      expect(emptyRes.isEmpty, isTrue);
      expect(emptyRes.emptyReason, RandomEmptyReason.categoryHasNoFoods);

      final RandomDrawResult filteredOutRes = randomizer.draw(
        allFoods: sampleFoods,
        profile: const UserProfile(allergens: <String>['tree_nut']),
        recentHistory: const <RandomHistoryEntry>[],
        category: const FoodCategory(
          id: 'nut_seed',
          name: '坚果与种子',
          shortName: '坚果',
          kind: CategoryKind.primary,
          sortOrder: 80,
        ),
      );
      expect(filteredOutRes.isEmpty, isTrue);
      expect(
        filteredOutRes.emptyReason,
        RandomEmptyReason.allFilteredByPreferences,
      );
      expect(filteredOutRes.excludedByAllergenCount, 1);
    });

    test('goal weights favor target traits while keeping positive floor for all categories', () {
      final FoodRandomizer randomizer = FoodRandomizer(random: Random(99));
      final Food chicken = sampleFoods.firstWhere((Food f) => f.id == 'chicken');
      final Food walnut = sampleFoods.firstWhere((Food f) => f.id == 'walnut');
      final Food broccoli = sampleFoods.firstWhere((Food f) => f.id == 'broccoli');

      final double chickenMuscleW = randomizer.computeWeight(
        food: chicken,
        profile: const UserProfile(fitnessGoal: FitnessGoal.muscleGain),
        recentHistory: const <RandomHistoryEntry>[],
        recentCategoryCounts: const <String, int>{},
        dislikedSet: const <String>{},
        applyCategoryDiversity: false,
      );
      final double walnutFatLossW = randomizer.computeWeight(
        food: walnut,
        profile: const UserProfile(fitnessGoal: FitnessGoal.fatLoss),
        recentHistory: const <RandomHistoryEntry>[],
        recentCategoryCounts: const <String, int>{},
        dislikedSet: const <String>{},
        applyCategoryDiversity: false,
      );
      final double broccoliFatLossW = randomizer.computeWeight(
        food: broccoli,
        profile: const UserProfile(fitnessGoal: FitnessGoal.fatLoss),
        recentHistory: const <RandomHistoryEntry>[],
        recentCategoryCounts: const <String, int>{},
        dislikedSet: const <String>{},
        applyCategoryDiversity: false,
      );

      expect(chickenMuscleW, greaterThan(1.0));
      expect(broccoliFatLossW, greaterThan(walnutFatLossW));
      // Nuts are never completely excluded even in fat loss mode.
      expect(walnutFatLossW, greaterThan(0.5));
    });
  });
}
