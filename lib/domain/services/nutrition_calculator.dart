import 'dart:math' as math;

import '../../core/constants/app_constants.dart';
import '../../core/utils/number_formatters.dart';
import '../entities/food.dart';
import '../entities/food_nutrition_state.dart';
import '../entities/nutrition_portion_result.dart';
import '../entities/user_profile.dart';

class NutritionCalculator {
  const NutritionCalculator();

  static const double minSafeWeightKg = 35.0;
  static const double maxSafeWeightKg = 150.0;
  static const double minSafeHeightCm = 130.0;
  static const double maxSafeHeightCm = 220.0;
  static const int minAdultAge = 18;
  static const int maxAdultAge = 65;
  static const int minMealsPerDay = 2;
  static const int maxMealsPerDay = 6;

  /// Converts weight between two nutrition states of the same food
  /// (for example raw <-> cooked or dry <-> cooked) using yield ratios.
  double convertWeight(
    double grams, {
    required FoodNutritionState from,
    required FoodNutritionState to,
  }) {
    if (grams <= 0) return 0;
    if (from.yieldFromBase <= 0 || to.yieldFromBase <= 0) {
      return grams;
    }
    return grams * (to.yieldFromBase / from.yieldFromBase);
  }

  /// Calculates daily reference energy (kcal) for a healthy adult.
  double estimateDailyEnergyKcal(UserProfile profile) {
    final double weight = profile.weightKg.clamp(
      minSafeWeightKg,
      maxSafeWeightKg,
    );
    final double height = profile.heightCm.clamp(
      minSafeHeightCm,
      maxSafeHeightCm,
    );
    final int age = profile.age.clamp(minAdultAge, maxAdultAge);
    final int workouts = profile.weeklyWorkouts.clamp(0, 7);

    final double bmrRef = 10.0 * weight + 6.25 * height - 5.0 * age - 78.0;
    final double workoutBonus = math.min(workouts * 35.0, 245.0);
    double tdee = bmrRef * profile.activityLevel.factor + workoutBonus;

    switch (profile.fitnessGoal) {
      case FitnessGoal.muscleGain:
        tdee += 250.0;
      case FitnessGoal.fatLoss:
        tdee = math.max(1300.0, tdee - 300.0);
      case FitnessGoal.maintenance:
        break;
    }
    return tdee;
  }

  /// Calculates daily reference protein target (g/day) for a healthy adult.
  double estimateDailyProteinGrams(UserProfile profile) {
    final double weight = profile.weightKg.clamp(
      minSafeWeightKg,
      maxSafeWeightKg,
    );
    final int workouts = profile.weeklyWorkouts.clamp(0, 7);

    final double gPerKg = switch (profile.fitnessGoal) {
      FitnessGoal.muscleGain => workouts >= 4 ? 1.80 : 1.60,
      FitnessGoal.fatLoss => workouts >= 4 ? 1.85 : 1.60,
      FitnessGoal.maintenance => workouts >= 3 ? 1.35 : 1.20,
    };
    return weight * gPerKg;
  }

  NutritionPortionResult calculate({
    required Food food,
    required UserProfile profile,
    String? stateCode,
  }) {
    final FoodNutritionState state = stateCode != null
        ? food.stateByCode(stateCode)
        : food.defaultState;

    final List<String> explanations = <String>[];
    final List<String> limitations = <String>[];

    final double clampedWeight = profile.weightKg.clamp(
      minSafeWeightKg,
      maxSafeWeightKg,
    );
    final double clampedHeight = profile.heightCm.clamp(
      minSafeHeightCm,
      maxSafeHeightCm,
    );
    final int clampedMeals = profile.mealsPerDay.clamp(
      minMealsPerDay,
      maxMealsPerDay,
    );
    final int clampedWorkouts = profile.weeklyWorkouts.clamp(0, 7);

    if (profile.weightKg != clampedWeight ||
        profile.heightCm != clampedHeight ||
        profile.mealsPerDay != clampedMeals ||
        profile.weeklyWorkouts != clampedWorkouts) {
      limitations.add(
        '部分个人资料超出常规成年人参考范围，已自动按安全边界校准（体重 '
        '${clampedWeight.toStringAsFixed(0)} kg、身高 ${clampedHeight.toStringAsFixed(0)} cm、'
        '每日 $clampedMeals 餐、每周训练 $clampedWorkouts 次）。',
      );
    }

    if (profile.requiresConservativeGuidance) {
      limitations.add(
        '已启用特殊人群保守参考模式（或年龄不在 $minAdultAge–$maxAdultAge 岁区间）：'
        '不直接套用普通成年人健身强化系数，仅提供该食材的温和常规单次份量，具体饮食请咨询医生或注册营养师。',
      );
      final double conservativeGrams = _roundAndClamp(
        state.typicalServingMinG +
            (state.typicalServingMaxG - state.typicalServingMinG) * 0.4,
        state.typicalServingMinG,
        state.typicalServingMaxG,
      );
      return _buildResult(
        food: food,
        state: state,
        recommendedGrams: conservativeGrams,
        dailyReferenceGuidance: _dailyGuidanceForGroup(food.portionGroup),
        explanations: <String>[
          '计量口径：${state.stateLabel}（${state.weightBasisLabel}）。',
          '保守单次参考区间：${NumberFormatters.formatGramsRange(state.typicalServingMinG, state.typicalServingMaxG)}（${state.weightBasisLabel}），'
              '本次取温和参考值约 ${NumberFormatters.formatGrams(conservativeGrams)}。',
        ],
        limitations: limitations,
        isFallbackEstimate: true,
      );
    }

    final UserProfile normalizedProfile = profile.copyWith(
      weightKg: clampedWeight,
      heightCm: clampedHeight,
      mealsPerDay: clampedMeals,
      weeklyWorkouts: clampedWorkouts,
    );

    explanations.add('计量口径：${state.stateLabel}（${state.weightBasisLabel}）。');

    return switch (food.portionGroup) {
      PortionGroup.highProtein => _calculateHighProtein(
        food: food,
        state: state,
        profile: normalizedProfile,
        explanations: explanations,
        limitations: limitations,
      ),
      PortionGroup.staple => _calculateStaple(
        food: food,
        state: state,
        profile: normalizedProfile,
        explanations: explanations,
        limitations: limitations,
      ),
      PortionGroup.vegetable => _calculateVegetable(
        food: food,
        state: state,
        profile: normalizedProfile,
        explanations: explanations,
        limitations: limitations,
      ),
      PortionGroup.fruit => _calculateFruit(
        food: food,
        state: state,
        profile: normalizedProfile,
        explanations: explanations,
        limitations: limitations,
      ),
      PortionGroup.nutSeed => _calculateNutSeed(
        food: food,
        state: state,
        profile: normalizedProfile,
        explanations: explanations,
        limitations: limitations,
      ),
      PortionGroup.legume => _calculateLegume(
        food: food,
        state: state,
        profile: normalizedProfile,
        explanations: explanations,
        limitations: limitations,
      ),
      PortionGroup.dairy => _calculateDairy(
        food: food,
        state: state,
        profile: normalizedProfile,
        explanations: explanations,
        limitations: limitations,
      ),
      PortionGroup.other => _calculateFallback(
        food: food,
        state: state,
        explanations: explanations,
        limitations: limitations,
      ),
    };
  }

  NutritionPortionResult _calculateHighProtein({
    required Food food,
    required FoodNutritionState state,
    required UserProfile profile,
    required List<String> explanations,
    required List<String> limitations,
  }) {
    final double dailyProtein = estimateDailyProteinGrams(profile);
    final double mealProteinTarget = (dailyProtein / profile.mealsPerDay).clamp(
      18.0,
      45.0,
    );
    final double singleFoodProteinTarget = mealProteinTarget * 0.75;

    explanations.add(
      '结合体重 ${profile.weightKg.toStringAsFixed(0)} kg、目标「${profile.fitnessGoal.label}」'
      '与每周训练 ${profile.weeklyWorkouts} 次，全天蛋白质参考目标约 ${dailyProtein.round()} g。',
    );
    explanations.add(
      '按每日 ${profile.mealsPerDay} 餐均衡分配，单餐参考蛋白约 ${mealProteinTarget.round()} g；'
      '考虑到整餐中主食和配菜也会提供部分蛋白质，单一高蛋白食材按单餐蛋白的 75%（约 ${singleFoodProteinTarget.round()} g）估算。',
    );

    bool isFallback = false;
    double rawGrams;
    if (state.proteinG != null && state.proteinG! >= 5.0) {
      rawGrams = (singleFoodProteinTarget / state.proteinG!) * 100.0;
      explanations.add(
        '每 100 g（${state.weightBasisLabel}）含蛋白质 ${state.proteinG!.toStringAsFixed(1)} g，'
        '折算并约束在常见单次合理范围 ${NumberFormatters.formatGramsRange(state.typicalServingMinG, state.typicalServingMaxG)} 内。',
      );
    } else {
      isFallback = true;
      rawGrams = (state.typicalServingMinG + state.typicalServingMaxG) / 2.0;
      limitations.add(
        '当前状态下蛋白质数据缺失或偏低，已回退至该食材的常规单次参考范围，请结合产品营养标签调整。',
      );
    }

    final double recommended = _roundAndClamp(
      rawGrams,
      state.typicalServingMinG,
      state.typicalServingMaxG,
    );

    return _buildResult(
      food: food,
      state: state,
      recommendedGrams: recommended,
      dailyReferenceGuidance:
          '全天蛋白质参考目标约 ${dailyProtein.round()} g（分散到各餐摄入，以下仅为本食材单次参考份量）。',
      explanations: explanations,
      limitations: limitations,
      isFallbackEstimate: isFallback,
    );
  }

  NutritionPortionResult _calculateStaple({
    required Food food,
    required FoodNutritionState state,
    required UserProfile profile,
    required List<String> explanations,
    required List<String> limitations,
  }) {
    final double tdee = estimateDailyEnergyKcal(profile);
    final double carbRatio = switch (profile.fitnessGoal) {
      FitnessGoal.muscleGain => 0.48,
      FitnessGoal.maintenance => 0.45,
      FitnessGoal.fatLoss => 0.38,
    };
    final double dailyCarbs = (tdee * carbRatio) / 4.0;
    final double singleFoodCarbTarget = (dailyCarbs / profile.mealsPerDay) * 0.75;

    explanations.add(
      '结合活动水平「${profile.activityLevel.label}」、训练频率与目标「${profile.fitnessGoal.label}」，'
      '估算日参考能量约 ${tdee.round()} kcal，其中碳水参考占比 ${(carbRatio * 100).round()}%（全天约 ${dailyCarbs.round()} g）。',
    );
    explanations.add(
      '按每日 ${profile.mealsPerDay} 餐分配，单次主食按单餐碳水的 75%（约 ${singleFoodCarbTarget.round()} g）估算。',
    );

    bool isFallback = false;
    double rawGrams;
    if (state.carbsG != null && state.carbsG! >= 8.0) {
      rawGrams = (singleFoodCarbTarget / state.carbsG!) * 100.0;
      explanations.add(
        '每 100 g（${state.weightBasisLabel}）含碳水化合物 ${state.carbsG!.toStringAsFixed(1)} g，'
        '并结合常见主食单次范围 ${NumberFormatters.formatGramsRange(state.typicalServingMinG, state.typicalServingMaxG)} 校准。',
      );
    } else {
      isFallback = true;
      rawGrams = (state.typicalServingMinG + state.typicalServingMaxG) / 2.0;
      limitations.add('当前状态下碳水化合物数据缺失，已回退至该主食常规单次参考范围。');
    }

    final double recommended = _roundAndClamp(
      rawGrams,
      state.typicalServingMinG,
      state.typicalServingMaxG,
    );

    return _buildResult(
      food: food,
      state: state,
      recommendedGrams: recommended,
      dailyReferenceGuidance:
          '全天碳水参考约 ${dailyCarbs.round()} g（中国居民膳食指南建议每日谷类 200–300 g 干重、薯类 50–100 g；以下为单次参考份量）。',
      explanations: explanations,
      limitations: limitations,
      isFallbackEstimate: isFallback,
    );
  }

  NutritionPortionResult _calculateVegetable({
    required Food food,
    required FoodNutritionState state,
    required UserProfile profile,
    required List<String> explanations,
    required List<String> limitations,
  }) {
    final double goalBias = switch (profile.fitnessGoal) {
      FitnessGoal.fatLoss => 0.78,
      FitnessGoal.maintenance => 0.52,
      FitnessGoal.muscleGain => 0.42,
    };
    final double mealAdjustment = profile.mealsPerDay >= 4 ? -0.10 : 0.0;
    final double weightAdjustment = ((profile.weightKg - 68.0) / 100.0).clamp(
      -0.08,
      0.10,
    );
    final double t = (goalBias + mealAdjustment + weightAdjustment).clamp(
      0.15,
      0.92,
    );

    final double rawGrams =
        state.typicalServingMinG +
        (state.typicalServingMaxG - state.typicalServingMinG) * t;
    final double recommended = _roundAndClamp(
      rawGrams,
      state.typicalServingMinG,
      state.typicalServingMaxG,
    );

    explanations.add(
      '参考《中国居民膳食指南》：健康成年人每日建议摄入新鲜蔬菜 300–500 g（深色蔬菜占一半）。',
    );
    explanations.add(
      profile.fitnessGoal == FitnessGoal.fatLoss
          ? '减脂期适当偏向单次推荐区间中上限，以增加膳食纤维与饱腹体积感。'
          : '结合每日 ${profile.mealsPerDay} 餐与当前目标「${profile.fitnessGoal.label}」，选取均衡且易消化的单次蔬菜份量。',
    );

    if (state.hasMissingAnyMacro) {
      limitations.add('部分营养素暂无测定值，不影响基于膳食指南范围的蔬菜份量推荐。');
    }

    return _buildResult(
      food: food,
      state: state,
      recommendedGrams: recommended,
      dailyReferenceGuidance:
          '每日蔬菜参考建议：新鲜蔬菜 300–500 g（建议分 2–3 餐并搭配不同颜色蔬菜，以下为单次参考份量）。',
      explanations: explanations,
      limitations: limitations,
      isFallbackEstimate: false,
    );
  }

  NutritionPortionResult _calculateFruit({
    required Food food,
    required FoodNutritionState state,
    required UserProfile profile,
    required List<String> explanations,
    required List<String> limitations,
  }) {
    double goalBias = switch (profile.fitnessGoal) {
      FitnessGoal.fatLoss => 0.30,
      FitnessGoal.maintenance => 0.52,
      FitnessGoal.muscleGain => 0.74,
    };
    if (profile.weeklyWorkouts >= 4 &&
        profile.fitnessGoal != FitnessGoal.fatLoss) {
      goalBias += 0.08;
    }
    if (state.energyKcal != null && state.energyKcal! > 90) {
      goalBias = math.min(goalBias, 0.55);
      explanations.add('该水果能量密度相对略高，单次份量偏向适中控制。');
    }

    final double t = goalBias.clamp(0.15, 0.90);
    final double rawGrams =
        state.typicalServingMinG +
        (state.typicalServingMaxG - state.typicalServingMinG) * t;
    final double recommended = _roundAndClamp(
      rawGrams,
      state.typicalServingMinG,
      state.typicalServingMaxG,
    );

    explanations.add(
      '参考《中国居民膳食指南》：健康成年人每日建议摄入新鲜水果 200–350 g（可食部），建议整果食用而非榨汁。',
    );
    explanations.add(
      '结合当前目标「${profile.fitnessGoal.label}」及可食部重量口径，给出单次适宜份量。',
    );

    return _buildResult(
      food: food,
      state: state,
      recommendedGrams: recommended,
      dailyReferenceGuidance:
          '每日水果参考建议：新鲜水果 200–350 g 可食部（以下为单次食用参考份量）。',
      explanations: explanations,
      limitations: limitations,
      isFallbackEstimate: false,
    );
  }

  NutritionPortionResult _calculateNutSeed({
    required Food food,
    required FoodNutritionState state,
    required UserProfile profile,
    required List<String> explanations,
    required List<String> limitations,
  }) {
    double goalBias = switch (profile.fitnessGoal) {
      FitnessGoal.fatLoss => 0.18,
      FitnessGoal.maintenance => 0.45,
      FitnessGoal.muscleGain => 0.78,
    };

    bool isFallback = false;
    if (state.fatG == null && state.energyKcal == null) {
      isFallback = true;
      limitations.add('缺少脂肪与能量密度数据，已按保守单次坚果份量给出参考。');
      goalBias = math.min(goalBias, 0.35);
    } else if ((state.fatG != null && state.fatG! >= 55.0) ||
        (state.energyKcal != null && state.energyKcal! >= 600.0)) {
      if (profile.fitnessGoal == FitnessGoal.fatLoss) {
        goalBias = math.min(goalBias, 0.15);
      }
      explanations.add(
        '该坚果/种子脂肪与能量密度较高（每 100 g 能量约 '
        '${NumberFormatters.formatNullableNumber(state.energyKcal, unit: 'kcal', decimals: 0)}），单次宜小份适量。',
      );
    }

    final double rawGrams =
        state.typicalServingMinG +
        (state.typicalServingMaxG - state.typicalServingMinG) * goalBias;
    final double recommended = _roundAndClamp(
      rawGrams,
      state.typicalServingMinG,
      state.typicalServingMaxG,
      step: 5.0,
    );

    explanations.add(
      '参考《中国居民膳食指南》：建议平均每日坚果约 10 g（每周 50–70 g）；健身人群结合能量目标控制在单次 10–30 g。',
    );

    return _buildResult(
      food: food,
      state: state,
      recommendedGrams: recommended,
      dailyReferenceGuidance:
          '膳食指南日常参考：坚果日均约 10 g（每周 50–70 g，优先原味非油炸；以下为单次加餐参考份量）。',
      explanations: explanations,
      limitations: limitations,
      isFallbackEstimate: isFallback,
    );
  }

  NutritionPortionResult _calculateLegume({
    required Food food,
    required FoodNutritionState state,
    required UserProfile profile,
    required List<String> explanations,
    required List<String> limitations,
  }) {
    final double dailyProtein = estimateDailyProteinGrams(profile);
    final double mealProteinTarget = (dailyProtein / profile.mealsPerDay).clamp(
      18.0,
      45.0,
    );
    final double singleLegumeProteinTarget = mealProteinTarget * 0.55;

    bool isFallback = false;
    double rawGrams;
    if (state.proteinG != null && state.proteinG! >= 6.0) {
      rawGrams = (singleLegumeProteinTarget / state.proteinG!) * 100.0;
      explanations.add(
        '结合体重与每日蛋白参考（约 ${dailyProtein.round()} g），按单餐蛋白的 55% 与豆制品常见单次份量综合估算。',
      );
    } else {
      isFallback = true;
      rawGrams = (state.typicalServingMinG + state.typicalServingMaxG) / 2.0;
      limitations.add('蛋白质数据不足，已采用常见豆类单次参考范围。');
    }

    final double recommended = _roundAndClamp(
      rawGrams,
      state.typicalServingMinG,
      state.typicalServingMaxG,
    );

    explanations.add(
      '参考《中国居民膳食指南》：建议每日大豆及坚果 25–35 g（折干大豆），豆制品按含水量折算后份量自然更高。',
    );

    return _buildResult(
      food: food,
      state: state,
      recommendedGrams: recommended,
      dailyReferenceGuidance:
          '每日大豆参考建议：折合干大豆 25–35 g（约等于北豆腐 70–100 g 或毛豆仁 60–90 g；以下为单次参考份量）。',
      explanations: explanations,
      limitations: limitations,
      isFallbackEstimate: isFallback,
    );
  }

  NutritionPortionResult _calculateDairy({
    required Food food,
    required FoodNutritionState state,
    required UserProfile profile,
    required List<String> explanations,
    required List<String> limitations,
  }) {
    final double dailyProtein = estimateDailyProteinGrams(profile);
    final double goalBias = switch (profile.fitnessGoal) {
      FitnessGoal.muscleGain => 0.72,
      FitnessGoal.fatLoss => 0.50,
      FitnessGoal.maintenance => 0.55,
    };

    double rawGrams =
        state.typicalServingMinG +
        (state.typicalServingMaxG - state.typicalServingMinG) * goalBias;

    if (state.proteinG != null && state.proteinG! >= 7.0) {
      final double proteinBased =
          ((dailyProtein / profile.mealsPerDay) * 0.55 / state.proteinG!) * 100;
      rawGrams = (rawGrams + proteinBased) / 2.0;
      explanations.add(
        '该乳制品蛋白密度较高（每 100 g 约 ${state.proteinG!.toStringAsFixed(1)} g），综合考虑全天蛋白目标与日常奶制品推荐量。',
      );
    } else {
      explanations.add('结合每日奶制品摄入建议与健身目标，给出适宜单次份量。');
    }

    final double recommended = _roundAndClamp(
      rawGrams,
      state.typicalServingMinG,
      state.typicalServingMaxG,
    );

    explanations.add('参考《中国居民膳食指南》：健康成年人每日建议摄入液态奶或相当量奶制品 300–500 g。');

    return _buildResult(
      food: food,
      state: state,
      recommendedGrams: recommended,
      dailyReferenceGuidance:
          '每日奶及奶制品参考建议：相当于液态奶 300–500 g（以下为单次参考份量）。',
      explanations: explanations,
      limitations: limitations,
      isFallbackEstimate: false,
    );
  }

  NutritionPortionResult _calculateFallback({
    required Food food,
    required FoodNutritionState state,
    required List<String> explanations,
    required List<String> limitations,
  }) {
    final double recommended = _roundAndClamp(
      (state.typicalServingMinG + state.typicalServingMaxG) / 2.0,
      state.typicalServingMinG,
      state.typicalServingMaxG,
    );
    limitations.add('该食材属于通用辅助类目，当前采用经核验的常见单次参考范围。');
    explanations.add('采用食材核验的常见单次食用量中位参考值。');

    return _buildResult(
      food: food,
      state: state,
      recommendedGrams: recommended,
      dailyReferenceGuidance: _dailyGuidanceForGroup(food.portionGroup),
      explanations: explanations,
      limitations: limitations,
      isFallbackEstimate: true,
    );
  }

  NutritionPortionResult _buildResult({
    required Food food,
    required FoodNutritionState state,
    required double recommendedGrams,
    required String dailyReferenceGuidance,
    required List<String> explanations,
    required List<String> limitations,
    required bool isFallbackEstimate,
  }) {
    final double minRange = _roundAndClamp(
      recommendedGrams * 0.88,
      state.typicalServingMinG,
      recommendedGrams,
      step: 5.0,
    );
    final double maxRange = _roundAndClamp(
      recommendedGrams * 1.12,
      recommendedGrams,
      state.typicalServingMaxG,
      step: 5.0,
    );
    final String rangeText = NumberFormatters.formatGramsRange(
      minRange,
      maxRange,
    );

    return NutritionPortionResult(
      foodId: food.id,
      state: state,
      recommendedGrams: recommendedGrams,
      minGrams: minRange,
      maxGrams: maxRange,
      weightBasisLabel: state.weightBasisLabel,
      singleServingSummary: '单次参考约 $rangeText（${state.weightBasisLabel}）',
      dailyReferenceGuidance: dailyReferenceGuidance,
      explanationSteps: List<String>.unmodifiable(explanations),
      limitations: List<String>.unmodifiable(limitations),
      disclaimer: AppConstants.standardNutritionDisclaimer,
      isFallbackEstimate: isFallbackEstimate,
      estimatedNutrients: state.scaledForGrams(recommendedGrams),
    );
  }

  double _roundAndClamp(
    double value,
    double minVal,
    double maxVal, {
    double step = 5.0,
  }) {
    final double safeMin = math.min(minVal, maxVal);
    final double safeMax = math.max(minVal, maxVal);
    final double clamped = value.clamp(safeMin, safeMax);
    final double rounded = NumberFormatters.roundToStep(clamped, step);
    return rounded.clamp(safeMin, safeMax);
  }

  String _dailyGuidanceForGroup(PortionGroup group) {
    return switch (group) {
      PortionGroup.highProtein => '建议将全天优质蛋白分散在各正餐中均衡摄入，本份量仅代表单次单食材参考。',
      PortionGroup.staple => '《中国居民膳食指南》建议成年人每日谷类 200–300 g（干重）与薯类 50–100 g。',
      PortionGroup.vegetable => '《中国居民膳食指南》建议成年人每日摄入新鲜蔬菜 300–500 g。',
      PortionGroup.fruit => '《中国居民膳食指南》建议成年人每日摄入新鲜水果 200–350 g（可食部）。',
      PortionGroup.nutSeed => '《中国居民膳食指南》建议每周坚果 50–70 g（日均约 10 g）。',
      PortionGroup.legume => '《中国居民膳食指南》建议每日大豆及坚果 25–35 g（折干豆）。',
      PortionGroup.dairy => '《中国居民膳食指南》建议每日奶及奶制品相当于液态奶 300–500 g。',
      PortionGroup.other => '请结合全天整体膳食多样化安排适量食用。',
    };
  }
}
