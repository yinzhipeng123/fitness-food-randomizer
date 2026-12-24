import 'dart:math' as math;

import '../entities/category.dart';
import '../entities/food.dart';
import '../entities/random_history_entry.dart';
import '../entities/user_profile.dart';

enum RandomEmptyReason {
  noApprovedFoods,
  categoryHasNoFoods,
  allFilteredByPreferences,
}

class RandomDrawResult {
  const RandomDrawResult({
    this.food,
    required this.eligibleCount,
    this.emptyReason,
    this.emptyMessage,
    this.excludedByAllergenCount = 0,
    this.excludedByUserCount = 0,
  });

  final Food? food;
  final int eligibleCount;
  final RandomEmptyReason? emptyReason;
  final String? emptyMessage;
  final int excludedByAllergenCount;
  final int excludedByUserCount;

  bool get isEmpty => food == null;
}

class FoodRandomizer {
  FoodRandomizer({math.Random? random}) : _random = random ?? math.Random();

  final math.Random _random;

  RandomDrawResult draw({
    required List<Food> allFoods,
    required UserProfile profile,
    required List<RandomHistoryEntry> recentHistory,
    FoodCategory? category,
    Set<String>? restrictToFoodIds,
    String? currentDisplayedFoodId,
  }) {
    final List<Food> approved = allFoods
        .where((Food f) => f.isApproved)
        .toList(growable: false);

    if (approved.isEmpty) {
      return const RandomDrawResult(
        eligibleCount: 0,
        emptyReason: RandomEmptyReason.noApprovedFoods,
        emptyMessage: '当前本地食材库中暂无已审核通过的食材。',
      );
    }

    Iterable<Food> scoped = approved;
    if (restrictToFoodIds != null) {
      scoped = scoped.where((Food f) => restrictToFoodIds.contains(f.id));
    }
    if (category != null) {
      scoped = scoped.where(category.matchesFood);
    }

    final List<Food> inScope = scoped.toList(growable: false);
    if (inScope.isEmpty) {
      return RandomDrawResult(
        eligibleCount: 0,
        emptyReason: RandomEmptyReason.categoryHasNoFoods,
        emptyMessage: category == null
            ? '当前候选列表中暂时没有食材。'
            : '「${category.name}」分类下暂时还没有可抽取的食材。',
      );
    }

    final Set<String> excludedSet = profile.excludedFoodIds.toSet();
    final Set<String> dislikedSet = profile.dislikedFoodIds.toSet();

    int excludedByAllergen = 0;
    int excludedByUser = 0;
    final List<Food> eligible = <Food>[];

    for (final Food food in inScope) {
      if (food.hasAnyAllergen(profile.allergens)) {
        excludedByAllergen++;
        continue;
      }
      if (excludedSet.contains(food.id)) {
        excludedByUser++;
        continue;
      }
      eligible.add(food);
    }

    if (eligible.isEmpty) {
      final String scopeLabel = category == null ? '当前范围' : '「${category.name}」';
      return RandomDrawResult(
        eligibleCount: 0,
        emptyReason: RandomEmptyReason.allFilteredByPreferences,
        emptyMessage:
            '$scopeLabel内共有 ${inScope.length} 种食材，但已根据你的过敏原（$excludedByAllergen 项）'
            '或排除设置（$excludedByUser 项）全部过滤。你可以切换其他分类，或在「我的」中调整过滤项。',
        excludedByAllergenCount: excludedByAllergen,
        excludedByUserCount: excludedByUser,
      );
    }

    // Avoid immediate consecutive repeat whenever at least 2 eligible foods exist.
    final String? lastFoodId = currentDisplayedFoodId ??
        (recentHistory.isNotEmpty ? recentHistory.first.foodId : null);
    List<Food> pool = eligible;
    if (eligible.length >= 2 && lastFoodId != null) {
      final List<Food> withoutLast = eligible
          .where((Food f) => f.id != lastFoodId)
          .toList(growable: false);
      if (withoutLast.isNotEmpty) {
        pool = withoutLast;
      }
    }

    final Map<String, Food> foodById = <String, Food>{
      for (final Food f in approved) f.id: f,
    };

    final Map<String, int> recentCategoryCounts = <String, int>{};
    if (category == null && restrictToFoodIds == null) {
      for (final RandomHistoryEntry entry in recentHistory.take(6)) {
        final Food? histFood = foodById[entry.foodId];
        if (histFood != null) {
          recentCategoryCounts[histFood.primaryCategoryId] =
              (recentCategoryCounts[histFood.primaryCategoryId] ?? 0) + 1;
        }
      }
    }

    final List<double> weights = <double>[];
    double totalWeight = 0.0;

    for (final Food candidate in pool) {
      final double w = computeWeight(
        food: candidate,
        profile: profile,
        recentHistory: recentHistory,
        recentCategoryCounts: recentCategoryCounts,
        dislikedSet: dislikedSet,
        applyCategoryDiversity: category == null && restrictToFoodIds == null,
      );
      weights.add(w);
      totalWeight += w;
    }

    final double roll = _random.nextDouble() * totalWeight;
    double cumulative = 0.0;
    Food picked = pool.last;
    for (int i = 0; i < pool.length; i++) {
      cumulative += weights[i];
      if (roll <= cumulative) {
        picked = pool[i];
        break;
      }
    }

    return RandomDrawResult(
      food: picked,
      eligibleCount: eligible.length,
      excludedByAllergenCount: excludedByAllergen,
      excludedByUserCount: excludedByUser,
    );
  }

  /// Exposed for deterministic inspection and unit testing of weighting rules.
  double computeWeight({
    required Food food,
    required UserProfile profile,
    required List<RandomHistoryEntry> recentHistory,
    required Map<String, int> recentCategoryCounts,
    required Set<String> dislikedSet,
    required bool applyCategoryDiversity,
  }) {
    double weight = 1.0;

    // 1. Fitness goal weighting (always retains positive floor for every food group).
    final Set<String> tags = food.nutritionTags.toSet();
    switch (profile.fitnessGoal) {
      case FitnessGoal.muscleGain:
        if (tags.contains('high_protein') ||
            tags.contains('complex_carb') ||
            tags.contains('muscle_friendly')) {
          weight *= 1.35;
        } else {
          weight *= 0.85;
        }
      case FitnessGoal.fatLoss:
        if (tags.contains('high_protein') ||
            tags.contains('high_fiber') ||
            tags.contains('high_satiety') ||
            tags.contains('low_energy_density')) {
          weight *= 1.35;
        } else if (food.portionGroup == PortionGroup.nutSeed) {
          weight *= 0.65;
        } else {
          weight *= 0.90;
        }
      case FitnessGoal.maintenance:
        if (tags.contains('antioxidant') || tags.contains('high_fiber')) {
          weight *= 1.10;
        } else {
          weight *= 1.00;
        }
    }

    // 2. Soft preference penalty for disliked foods.
    if (dislikedSet.contains(food.id)) {
      weight *= 0.15;
    }

    // 3. Recent-20 history recency decay.
    final List<RandomHistoryEntry> window = recentHistory.take(20).toList();
    double recencyScore = 0.0;
    for (int i = 0; i < window.length; i++) {
      if (window[i].foodId == food.id) {
        recencyScore += (20 - i) / 20.0;
      }
    }
    if (recencyScore > 0) {
      final double decay = math.max(0.20, 1.0 / (1.0 + recencyScore * 1.4));
      weight *= decay;
    }

    // 4. Category diversity balancing in "All" mode.
    if (applyCategoryDiversity) {
      final int catAppearances =
          recentCategoryCounts[food.primaryCategoryId] ?? 0;
      if (catAppearances == 0) {
        weight *= 1.35;
      } else {
        weight *= 1.0 / (1.0 + 0.5 * catAppearances);
      }
    }

    return math.max(weight, 0.05);
  }
}
