import 'dart:math' as math;

import '../../core/constants/app_constants.dart';
import '../../core/utils/number_formatters.dart';
import '../entities/daily_nutrition_targets.dart';
import '../entities/food.dart';
import '../entities/food_nutrition_state.dart';
import '../entities/nutrition_portion_result.dart';
import '../entities/user_profile.dart';
import 'food_guidance_generator.dart';

class NutritionCalculator {
  const NutritionCalculator({
    this.guidanceGenerator = const FoodGuidanceGenerator(),
  });

  final FoodGuidanceGenerator guidanceGenerator;

  static const double minSafeWeightKg = 35.0;
  static const double maxSafeWeightKg = 150.0;
  static const double minSafeHeightCm = 130.0;
  static const double maxSafeHeightCm = 220.0;
  static const int minAdultAge = UserProfile.minStandardAdultAge;
  static const int maxAdultAge = UserProfile.maxStandardAdultAge;
  static const int minMealsPerDay = 2;
  static const int maxMealsPerDay = 6;

  static const String formulaCitation =
      'Mifflin-St Jeor (1990) BMR + 活动系数与训练能耗 + ISSN (2017) 运动蛋白共识 + 《中国居民膳食营养素参考摄入量（2023）》与《中国居民膳食指南（2022）》';

  /// Converts weight between two nutrition states of the same food
  /// (for example raw <-> cooked or dry <-> cooked) using yield ratios.
  double convertWeight(
    double grams, {
    required FoodNutritionState from,
    required FoodNutritionState to,
  }) {
    if (!grams.isFinite || grams <= 0) return 0;
    if (!from.yieldFromBase.isFinite ||
        !to.yieldFromBase.isFinite ||
        from.yieldFromBase <= 0 ||
        to.yieldFromBase <= 0) {
      return grams;
    }
    return grams * (to.yieldFromBase / from.yieldFromBase);
  }

  /// Calculates complete daily energy and macronutrient reference targets
  /// (BMR, TDEE, daily energy range, protein, fat, carbs) from [profile].
  DailyNutritionTargets calculateDailyTargets(UserProfile profile) {
    final double rawWeight =
        profile.weightKg.isFinite && profile.weightKg > 0
            ? profile.weightKg
            : 68.0;
    final double rawHeight =
        profile.heightCm.isFinite && profile.heightCm > 0
            ? profile.heightCm
            : 172.0;

    final double weight = rawWeight.clamp(minSafeWeightKg, maxSafeWeightKg);
    final double height = rawHeight.clamp(minSafeHeightCm, maxSafeHeightCm);
    final int clampedAge = profile.age.clamp(minAdultAge, maxAdultAge);
    final int workouts = profile.weeklyWorkouts.clamp(0, 7);
    final int meals = profile.mealsPerDay.clamp(minMealsPerDay, maxMealsPerDay);

    final double heightM = height / 100.0;
    final double bmi = weight / (heightM * heightM);

    // For BMI >= 30.0, use evidence-based Adjusted Body Weight (AdjBW) for
    // macro g/kg reference so adipose mass does not over-inflate protein goals.
    final bool useAdjustedWeight =
        bmi >= UserProfile.adjustedWeightBmiThreshold;
    final double idealUpperWeight = 24.0 * heightM * heightM;
    final double refWeight = useAdjustedWeight
        ? idealUpperWeight + 0.25 * (weight - idealUpperWeight)
        : weight;

    final List<ConservativeModeReason> conservativeReasons =
        profile.conservativeModeReasons;
    final bool isConservative = conservativeReasons.isNotEmpty;
    final List<String> missingFields = profile.missingProfileFields;
    final bool usesNeutralSex = profile.sex == BiologicalSex.unspecified;

    // 1. Mifflin-St Jeor BMR (1990): uses exact male (+5), female (-161),
    //    or explicit neutral conservative midpoint (-78) when sex is absent.
    final double bmr = math.max(
      900.0,
      10.0 * weight +
          6.25 * height -
          5.0 * clampedAge +
          profile.sex.mifflinOffset,
    );

    // 2. Daily workout expenditure (~4.5 kcal/kg per ~50-min training session,
    //    averaged across 7 days) + non-exercise daily activity PAL factor.
    final double workoutBonus = (workouts * (4.5 * refWeight)) / 7.0;
    final double tdee = bmr * profile.activityLevel.factor + workoutBonus;

    // 3. Safe daily energy floor: never emit unsafe crash-diet recommendations.
    final double sexFloorBase = switch (profile.sex) {
      BiologicalSex.male => 1500.0,
      BiologicalSex.female => 1200.0,
      BiologicalSex.unspecified => 1350.0,
    };
    final double safeEnergyFloor = math.max(sexFloorBase, bmr * 1.05);

    // 4. Goal-driven daily energy target.
    bool lowBmiDeficitProtection = false;
    double targetEnergy;
    if (isConservative) {
      // Conservative mode: avoid aggressive fitness bulk/cut swings.
      if (conservativeReasons.contains(ConservativeModeReason.severeObesity) &&
          profile.fitnessGoal == FitnessGoal.fatLoss &&
          !conservativeReasons.contains(ConservativeModeReason.minorAge) &&
          !conservativeReasons.contains(
            ConservativeModeReason.pregnantOrLactating,
          ) &&
          !conservativeReasons.contains(
            ConservativeModeReason.medicalDietaryRestriction,
          )) {
        // Gentle medically cautious reduction (~10%, capped at 300 kcal, well above safe floor)
        final double gentleDeficit = (tdee * 0.10).clamp(150.0, 300.0);
        targetEnergy = math.max(safeEnergyFloor, tdee - gentleDeficit);
      } else {
        targetEnergy = math.max(safeEnergyFloor, tdee);
      }
    } else {
      switch (profile.fitnessGoal) {
        case FitnessGoal.muscleGain:
          final double pct = usesNeutralSex ? 0.08 : 0.10;
          final double surplus = (tdee * pct).clamp(
            usesNeutralSex ? 150.0 : 180.0,
            usesNeutralSex ? 260.0 : 350.0,
          );
          targetEnergy = tdee + surplus;
        case FitnessGoal.fatLoss:
          if (bmi < UserProfile.mildUnderweightBmiThreshold) {
            lowBmiDeficitProtection = true;
            targetEnergy = math.max(safeEnergyFloor, tdee);
          } else {
            final double pct = usesNeutralSex ? 0.12 : 0.15;
            final double deficit = (tdee * pct).clamp(
              usesNeutralSex ? 200.0 : 250.0,
              usesNeutralSex ? 350.0 : 450.0,
            );
            targetEnergy = math.max(safeEnergyFloor, tdee - deficit);
          }
        case FitnessGoal.maintenance:
          targetEnergy = math.max(safeEnergyFloor, tdee);
      }
    }

    final double energyMin = math.max(safeEnergyFloor, targetEnergy - 100.0);
    final double energyMax = targetEnergy + 100.0;

    // 5. Daily protein target (g/day): continuous smooth function of goal,
    //    weekly training sessions (0..7), biological sex lean factor, and refWeight.
    final double proteinGPerKg;
    if (isConservative) {
      if (conservativeReasons.contains(ConservativeModeReason.olderAdultAge)) {
        proteinGPerKg = 1.10; // PROT-AGE conservative older-adult baseline
      } else {
        proteinGPerKg = 1.05; // Gentle conservative baseline
      }
    } else {
      final double baseGPerKg = switch (profile.fitnessGoal) {
        FitnessGoal.muscleGain => 1.55 + workouts * 0.06,
        FitnessGoal.fatLoss => 1.70 + workouts * 0.065,
        FitnessGoal.maintenance => 1.10 + workouts * 0.05,
      };
      proteinGPerKg = (baseGPerKg * profile.sex.proteinLeanFactor).clamp(
        1.00,
        2.20,
      );
    }
    final double proteinGrams = refWeight * proteinGPerKg;
    final double proteinMin = math.max(refWeight * 0.9, proteinGrams * 0.92);
    final double proteinMax = proteinGrams * 1.08;

    // 6. Daily fat target (g/day): AMDR 20–30% energy, with hormone-protection
    //    floor (>= 0.65 g/kg refWeight and >= 20% target energy).
    final double fatRatio = isConservative
        ? 0.27
        : switch (profile.fitnessGoal) {
            FitnessGoal.muscleGain => 0.25,
            FitnessGoal.fatLoss => 0.24,
            FitnessGoal.maintenance => 0.27,
          };
    final double fatFloor = math.max(
      0.65 * refWeight,
      (targetEnergy * 0.20) / 9.0,
    );
    double fatGrams = math.max(fatFloor, (targetEnergy * fatRatio) / 9.0);

    // 7. Daily carbohydrate target (g/day): derived coherently from remaining
    //    energy balance, with safety floor to prevent extreme low-carb diets.
    final double carbFloor = math.min(
      math.max(100.0, 2.0 * refWeight),
      (targetEnergy * 0.40) / 4.0,
    );
    double carbsGrams =
        (targetEnergy - (proteinGrams * 4.0 + fatGrams * 9.0)) / 4.0;
    if (carbsGrams < carbFloor) {
      carbsGrams = carbFloor;
      fatGrams = math.max(
        0.60 * refWeight,
        (targetEnergy - proteinGrams * 4.0 - carbsGrams * 4.0) / 9.0,
      );
    }
    carbsGrams = math.max(80.0, carbsGrams);

    final double fatMin = math.max(0.60 * refWeight, fatGrams * 0.90);
    final double fatMax = fatGrams * 1.10;
    final double carbsMin = math.max(80.0, carbsGrams * 0.90);
    final double carbsMax = carbsGrams * 1.10;

    // 8. Build exact, transparent, non-conflated safety notices & strategy text.
    final List<String> safetyNotices = _buildSafetyNotices(
      profile: profile,
      clampedWeight: weight,
      clampedHeight: height,
      clampedMeals: meals,
      clampedWorkouts: workouts,
      bmi: bmi,
      useAdjustedWeight: useAdjustedWeight,
      refWeight: refWeight,
      conservativeReasons: conservativeReasons,
      usesNeutralSex: usesNeutralSex,
      lowBmiDeficitProtection: lowBmiDeficitProtection,
    );

    final String strategySummary = _buildDailyStrategySummary(
      goal: profile.fitnessGoal,
      isConservative: isConservative,
      usesNeutralSex: usesNeutralSex,
      lowBmiDeficitProtection: lowBmiDeficitProtection,
      targetEnergy: targetEnergy,
      tdee: tdee,
    );

    return DailyNutritionTargets(
      bmrKcal: bmr,
      tdeeKcal: tdee,
      workoutBonusKcal: workoutBonus,
      targetEnergyKcal: targetEnergy,
      energyMinKcal: energyMin,
      energyMaxKcal: energyMax,
      proteinGrams: proteinGrams,
      proteinMinGrams: proteinMin,
      proteinMaxGrams: proteinMax,
      fatGrams: fatGrams,
      fatMinGrams: fatMin,
      fatMaxGrams: fatMax,
      carbsGrams: carbsGrams,
      carbsMinGrams: carbsMin,
      carbsMaxGrams: carbsMax,
      bmi: bmi,
      macroReferenceWeightKg: refWeight,
      usedAdjustedBodyWeight: useAdjustedWeight,
      goal: profile.fitnessGoal,
      sex: profile.sex,
      mealsPerDay: meals,
      weeklyWorkouts: workouts,
      conservativeReasons: conservativeReasons,
      missingProfileFields: missingFields,
      hasLowBmiDeficitProtection: lowBmiDeficitProtection,
      strategySummary: strategySummary,
      safetyNotices: List<String>.unmodifiable(safetyNotices),
      formulaReference: formulaCitation,
    );
  }

  /// Calculates daily target energy (kcal) from [calculateDailyTargets].
  double estimateDailyEnergyKcal(UserProfile profile) =>
      calculateDailyTargets(profile).targetEnergyKcal;

  /// Calculates daily reference protein target (g/day) from [calculateDailyTargets].
  double estimateDailyProteinGrams(UserProfile profile) =>
      calculateDailyTargets(profile).proteinGrams;

  NutritionPortionResult calculate({
    required Food food,
    required UserProfile profile,
    String? stateCode,
  }) {
    final FoodNutritionState state = stateCode != null
        ? food.stateByCode(stateCode)
        : food.defaultState;

    final DailyNutritionTargets targets = calculateDailyTargets(profile);
    final List<String> explanations = <String>[
      '计量口径：${state.stateLabel}（${state.weightBasisLabel}）。',
      '每日基线估算：BMR 约 ${targets.bmrKcal.round()} kcal、TDEE 约 ${targets.tdeeKcal.round()} kcal'
          '（性别：${profile.sex.label}，活动：${profile.activityLevel.label}，训练 ${targets.weeklyWorkouts} 次/周）。',
      '全天目标（${profile.fitnessGoal.label}）：能量 ${targets.energyMinKcal.round()}–${targets.energyMaxKcal.round()} kcal'
          '，蛋白约 ${targets.proteinGrams.round()} g，脂肪约 ${targets.fatGrams.round()} g，碳水约 ${targets.carbsGrams.round()} g。',
    ];
    final List<String> limitations = List<String>.from(targets.safetyNotices);

    final bool isHighFatProtein =
        food.portionGroup == PortionGroup.highProtein &&
        state.fatG != null &&
        state.fatG! >= 8.0;
    final bool isAvocadoLikeFruit =
        food.portionGroup == PortionGroup.fruit &&
        state.fatG != null &&
        state.fatG! >= 10.0;
    final bool isOilLikeOther =
        food.portionGroup == PortionGroup.other &&
        state.fatG != null &&
        state.fatG! >= 80.0;

    final double step = _roundingStepForState(state);

    if (targets.isConservativeMode) {
      // Conservative mode: gentle, meal-count-aware portion strictly bounded
      // inside the lower-to-mid safe single-serving zone (no aggressive fitness scaling).
      final double mealFactor = (3.0 / targets.mealsPerDay).clamp(0.75, 1.15);
      final double baseMid =
          state.typicalServingMinG +
          (state.typicalServingMaxG - state.typicalServingMinG) * 0.40;
      final double conservativeGrams = _roundAndClamp(
        baseMid * mealFactor,
        state.typicalServingMinG,
        state.typicalServingMaxG,
        step: step,
      );
      explanations.add(
        '保守单次参考：因已启用保守保护，不套用普通成年人健身强化系数，结合每日 ${targets.mealsPerDay} 餐节奏在常规安全区间 '
        '${NumberFormatters.formatGramsRange(state.typicalServingMinG, state.typicalServingMaxG)} 内取温和参考约 '
        '${NumberFormatters.formatGrams(conservativeGrams)}。',
      );
      return _buildResult(
        food: food,
        state: state,
        targets: targets,
        recommendedGrams: conservativeGrams,
        step: step,
        dailyReferenceGuidance: _dailyGuidanceForGroup(
          food.portionGroup,
          targets,
        ),
        explanations: explanations,
        limitations: limitations,
        isFallbackEstimate: true,
        isHighFatProtein: isHighFatProtein,
        isAvocadoLikeFruit: isAvocadoLikeFruit,
        isOilLikeOther: isOilLikeOther,
      );
    }

    return switch (food.portionGroup) {
      PortionGroup.highProtein => _calculateHighProtein(
        food: food,
        state: state,
        targets: targets,
        step: step,
        explanations: explanations,
        limitations: limitations,
        isHighFatProtein: isHighFatProtein,
      ),
      PortionGroup.staple => _calculateStaple(
        food: food,
        state: state,
        targets: targets,
        step: step,
        explanations: explanations,
        limitations: limitations,
      ),
      PortionGroup.vegetable => _calculateVegetable(
        food: food,
        state: state,
        targets: targets,
        step: step,
        explanations: explanations,
        limitations: limitations,
      ),
      PortionGroup.fruit => _calculateFruit(
        food: food,
        state: state,
        targets: targets,
        step: step,
        explanations: explanations,
        limitations: limitations,
        isAvocadoLikeFruit: isAvocadoLikeFruit,
      ),
      PortionGroup.nutSeed => _calculateNutSeed(
        food: food,
        state: state,
        targets: targets,
        step: step,
        explanations: explanations,
        limitations: limitations,
      ),
      PortionGroup.legume => _calculateLegume(
        food: food,
        state: state,
        targets: targets,
        step: step,
        explanations: explanations,
        limitations: limitations,
      ),
      PortionGroup.dairy => _calculateDairy(
        food: food,
        state: state,
        targets: targets,
        step: step,
        explanations: explanations,
        limitations: limitations,
      ),
      PortionGroup.other => _calculateOther(
        food: food,
        state: state,
        targets: targets,
        step: step,
        explanations: explanations,
        limitations: limitations,
        isOilLikeOther: isOilLikeOther,
      ),
    };
  }

  NutritionPortionResult _calculateHighProtein({
    required Food food,
    required FoodNutritionState state,
    required DailyNutritionTargets targets,
    required double step,
    required List<String> explanations,
    required List<String> limitations,
    required bool isHighFatProtein,
  }) {
    final double mealP = targets.mealProteinBudgetG;
    final double mealF = targets.mealFatBudgetG;
    final double mealE = targets.mealEnergyBudgetKcal;
    final double targetSingleP = (mealP * 0.72).clamp(14.0, 38.0);

    bool isFallback = false;
    double rawGrams;

    if (state.proteinG != null && state.proteinG! >= 5.0) {
      rawGrams = (targetSingleP / state.proteinG!) * 100.0;
      explanations.add(
        '按每日 ${targets.mealsPerDay} 餐分配，单餐蛋白预算约 ${mealP.round()} g；单一高蛋白主菜按单餐蛋白的 72%（约 ${targetSingleP.round()} g）估算，'
        '结合每 100 g 含蛋白 ${state.proteinG!.toStringAsFixed(1)} g 初算约 ${rawGrams.round()} g。',
      );

      // Apply real fat & energy meal-budget ceilings so fattier meats/fish do
      // not silently blow a fat-loss meal's fat or calorie budget.
      final double maxFatShare = switch (targets.goal) {
        FitnessGoal.fatLoss => 0.58,
        FitnessGoal.maintenance => 0.78,
        FitnessGoal.muscleGain => 0.90,
      };
      final double maxEnergyShare = switch (targets.goal) {
        FitnessGoal.fatLoss => 0.42,
        FitnessGoal.maintenance => 0.48,
        FitnessGoal.muscleGain => 0.55,
      };

      bool cappedByBudget = false;
      if (isHighFatProtein && state.fatG != null && state.fatG! > 0) {
        final double fatCapGrams = (mealF * maxFatShare / state.fatG!) * 100.0;
        if (fatCapGrams < rawGrams) {
          rawGrams = fatCapGrams;
          cappedByBudget = true;
        }
      }
      if (state.energyKcal != null && state.energyKcal! > 0) {
        final double energyCapGrams =
            (mealE * maxEnergyShare / state.energyKcal!) * 100.0;
        if (energyCapGrams < rawGrams) {
          rawGrams = energyCapGrams;
          cappedByBudget = true;
        }
      }

      if (cappedByBudget) {
        explanations.add(
          '结合单餐脂肪预算（约 ${mealF.round()} g）与单餐能量预算（约 ${mealE.round()} kcal）校验，避免高脂蛋白类食材占满全餐热量，已自动微调至更平衡的份量。',
        );
      }
      explanations.add(
        '最终约束在该食材常见合理单次上限与下限 ${NumberFormatters.formatGramsRange(state.typicalServingMinG, state.typicalServingMaxG)}（${state.weightBasisLabel}）内。',
      );
    } else {
      isFallback = true;
      rawGrams = (state.typicalServingMinG + state.typicalServingMaxG) / 2.0;
      limitations.add(
        '当前状态下蛋白质数据缺失或偏低，已回退至该食材常规单次参考范围，请结合产品营养标签调整。',
      );
    }

    final double recommended = _roundAndClamp(
      rawGrams,
      state.typicalServingMinG,
      state.typicalServingMaxG,
      step: step,
    );

    return _buildResult(
      food: food,
      state: state,
      targets: targets,
      recommendedGrams: recommended,
      step: step,
      dailyReferenceGuidance:
          '全天蛋白质参考约 ${targets.proteinGrams.round()} g（建议分散在 ${targets.mealsPerDay} 餐中摄入；以下仅为本食材单次参考份量）。',
      explanations: explanations,
      limitations: limitations,
      isFallbackEstimate: isFallback,
      isHighFatProtein: isHighFatProtein,
    );
  }

  NutritionPortionResult _calculateStaple({
    required Food food,
    required FoodNutritionState state,
    required DailyNutritionTargets targets,
    required double step,
    required List<String> explanations,
    required List<String> limitations,
  }) {
    final double mealC = targets.mealCarbBudgetG;
    final double mealE = targets.mealEnergyBudgetKcal;
    final double carbShare = switch (targets.goal) {
      FitnessGoal.muscleGain => 0.46,
      FitnessGoal.maintenance => 0.40,
      FitnessGoal.fatLoss => 0.34,
    };
    final double energyShare = switch (targets.goal) {
      FitnessGoal.muscleGain => 0.30,
      FitnessGoal.maintenance => 0.26,
      FitnessGoal.fatLoss => 0.22,
    };

    bool isFallback = false;
    double rawGrams;

    if (state.carbsG != null && state.carbsG! >= 8.0) {
      final double byCarbs = (mealC * carbShare / state.carbsG!) * 100.0;
      final double byEnergy =
          (state.energyKcal != null && state.energyKcal! > 0)
          ? (mealE * energyShare / state.energyKcal!) * 100.0
          : byCarbs;
      rawGrams = byCarbs * 0.55 + byEnergy * 0.45;
      explanations.add(
        '按每日 ${targets.mealsPerDay} 餐分配，单餐碳水预算约 ${mealC.round()} g、单餐能量约 ${mealE.round()} kcal；'
        '结合目标「${targets.goal.label}」，单次主食按单餐碳水的 ${(carbShare * 100).round()}% 与单餐能量的 ${(energyShare * 100).round()}% 综合估算。',
      );
      explanations.add(
        '每 100 g（${state.weightBasisLabel}）含碳水 ${state.carbsG!.toStringAsFixed(1)} g，'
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
      step: step,
    );

    return _buildResult(
      food: food,
      state: state,
      targets: targets,
      recommendedGrams: recommended,
      step: step,
      dailyReferenceGuidance:
          '全天碳水参考约 ${targets.carbsGrams.round()} g（《中国居民膳食指南》建议每日谷类 200–300 g 干重、薯类 50–100 g；以下为单次参考份量）。',
      explanations: explanations,
      limitations: limitations,
      isFallbackEstimate: isFallback,
    );
  }

  NutritionPortionResult _calculateVegetable({
    required Food food,
    required FoodNutritionState state,
    required DailyNutritionTargets targets,
    required double step,
    required List<String> explanations,
    required List<String> limitations,
  }) {
    final double dailyVegBase = switch (targets.goal) {
      FitnessGoal.fatLoss => 480.0,
      FitnessGoal.maintenance => 400.0,
      FitnessGoal.muscleGain => 350.0,
    };
    final double energyScale = (targets.tdeeKcal / 2200.0).clamp(0.85, 1.18);
    final double vegMeals = targets.mealsPerDay >= 3
        ? math.max(2.0, targets.mealsPerDay - 1.0)
        : targets.mealsPerDay.toDouble();
    final double refSingleVeg = (dailyVegBase * energyScale) / vegMeals;
    final double ratio = ((refSingleVeg - 100.0) / 160.0).clamp(0.12, 0.92);

    final double rawGrams =
        state.typicalServingMinG +
        (state.typicalServingMaxG - state.typicalServingMinG) * ratio;
    final double recommended = _roundAndClamp(
      rawGrams,
      state.typicalServingMinG,
      state.typicalServingMaxG,
      step: step,
    );

    explanations.add(
      '参考《中国居民膳食指南（2022）》每日新鲜蔬菜 300–500 g 建议，结合你的 TDEE（约 ${targets.tdeeKcal.round()} kcal）、'
      '目标「${targets.goal.label}」与每日 ${targets.mealsPerDay} 餐习惯动态映射单次参考份量。',
    );
    explanations.add(
      targets.goal == FitnessGoal.fatLoss
          ? '减脂模式在安全范围内适当偏向单次推荐中上限，利用低能量密度体积感与膳食纤维提升饱腹感。'
          : '在满足微营养素和纤维需求的同时，避免过多蔬菜体积影响正餐能量与蛋白摄入完成度。',
    );

    if (state.hasMissingAnyMacro) {
      limitations.add('部分营养素暂无测定值，不影响基于膳食指南与能量规模的蔬菜份量推荐。');
    }

    return _buildResult(
      food: food,
      state: state,
      targets: targets,
      recommendedGrams: recommended,
      step: step,
      dailyReferenceGuidance:
          '每日蔬菜参考建议：新鲜蔬菜 300–500 g（深色蔬菜占一半，建议分 2–3 餐搭配不同颜色蔬菜；以下为单次参考份量）。',
      explanations: explanations,
      limitations: limitations,
      isFallbackEstimate: false,
    );
  }

  NutritionPortionResult _calculateFruit({
    required Food food,
    required FoodNutritionState state,
    required DailyNutritionTargets targets,
    required double step,
    required List<String> explanations,
    required List<String> limitations,
    required bool isAvocadoLikeFruit,
  }) {
    final double mealE = targets.mealEnergyBudgetKcal;
    final double mealC = targets.mealCarbBudgetG;
    final double mealF = targets.mealFatBudgetG;

    bool isFallback = false;
    double rawGrams;

    if (isAvocadoLikeFruit && state.fatG != null && state.fatG! > 0) {
      final double fatShare = switch (targets.goal) {
        FitnessGoal.muscleGain => 0.45,
        FitnessGoal.maintenance => 0.38,
        FitnessGoal.fatLoss => 0.30,
      };
      rawGrams = (mealF * fatShare / state.fatG!) * 100.0;
      explanations.add(
        '该水果属于高单不饱和脂肪型（每 100 g 含脂肪 ${state.fatG!.toStringAsFixed(1)} g），'
        '按单餐脂肪预算（约 ${mealF.round()} g）的 ${(fatShare * 100).round()}% 动态换算单次份量。',
      );
    } else if (state.energyKcal != null && state.energyKcal! > 0) {
      final double energyShare = switch (targets.goal) {
        FitnessGoal.muscleGain => 0.16,
        FitnessGoal.maintenance => 0.13,
        FitnessGoal.fatLoss => 0.10,
      };
      final double carbShare = switch (targets.goal) {
        FitnessGoal.muscleGain => 0.24,
        FitnessGoal.maintenance => 0.20,
        FitnessGoal.fatLoss => 0.16,
      };
      final double byEnergy = (mealE * energyShare / state.energyKcal!) * 100.0;
      final double byCarbs = (state.carbsG != null && state.carbsG! >= 3.0)
          ? (mealC * carbShare / state.carbsG!) * 100.0
          : byEnergy;
      rawGrams = byEnergy * 0.50 + byCarbs * 0.50;
      explanations.add(
        '参考《中国居民膳食指南》每日水果 200–350 g 可食部建议，结合你单餐能量（约 ${mealE.round()} kcal）'
        '与碳水预算（约 ${mealC.round()} g）及该水果能量密度动态计算，建议整果食用而非榨汁。',
      );
    } else {
      isFallback = true;
      rawGrams = (state.typicalServingMinG + state.typicalServingMaxG) / 2.0;
      limitations.add('缺少水果能量与碳水数据，已采用常见单次可食部参考范围。');
    }

    final double recommended = _roundAndClamp(
      rawGrams,
      state.typicalServingMinG,
      state.typicalServingMaxG,
      step: step,
    );

    return _buildResult(
      food: food,
      state: state,
      targets: targets,
      recommendedGrams: recommended,
      step: step,
      dailyReferenceGuidance: isAvocadoLikeFruit
          ? '牛油果能量与脂肪密度高于普通水果，建议纳入全天优质脂肪配额（全天脂肪参考约 ${targets.fatGrams.round()} g）。'
          : '每日水果参考建议：新鲜水果 200–350 g 可食部（以下为单次食用参考份量）。',
      explanations: explanations,
      limitations: limitations,
      isFallbackEstimate: isFallback,
      isAvocadoLikeFruit: isAvocadoLikeFruit,
    );
  }

  NutritionPortionResult _calculateNutSeed({
    required Food food,
    required FoodNutritionState state,
    required DailyNutritionTargets targets,
    required double step,
    required List<String> explanations,
    required List<String> limitations,
  }) {
    final double mealF = targets.mealFatBudgetG;
    final double mealE = targets.mealEnergyBudgetKcal;
    final double fatShare = switch (targets.goal) {
      FitnessGoal.muscleGain => 0.46,
      FitnessGoal.maintenance => 0.36,
      FitnessGoal.fatLoss => 0.25,
    };
    final double energyShare = switch (targets.goal) {
      FitnessGoal.muscleGain => 0.17,
      FitnessGoal.maintenance => 0.14,
      FitnessGoal.fatLoss => 0.10,
    };

    bool isFallback = false;
    double rawGrams;

    if ((state.fatG != null && state.fatG! >= 10.0) ||
        (state.energyKcal != null && state.energyKcal! > 0)) {
      final double byFat = (state.fatG != null && state.fatG! >= 10.0)
          ? (mealF * fatShare / state.fatG!) * 100.0
          : double.infinity;
      final double byEnergy =
          (state.energyKcal != null && state.energyKcal! > 0)
          ? (mealE * energyShare / state.energyKcal!) * 100.0
          : double.infinity;
      rawGrams = math.min(byFat, byEnergy);
      explanations.add(
        '结合你全天脂肪参考约 ${targets.fatGrams.round()} g（单餐约 ${mealF.round()} g）及目标「${targets.goal.label}」，'
        '同时受单餐脂肪占比（${(fatShare * 100).round()}%）与单餐能量占比（${(energyShare * 100).round()}%）双约束动态换算，避免高脂坚果无意超卡。',
      );
    } else {
      isFallback = true;
      rawGrams = state.typicalServingMinG +
          (state.typicalServingMaxG - state.typicalServingMinG) * 0.35;
      limitations.add('缺少脂肪与能量密度数据，已按保守单次坚果份量给出参考。');
    }

    final double recommended = _roundAndClamp(
      rawGrams,
      state.typicalServingMinG,
      state.typicalServingMaxG,
      step: step,
    );

    explanations.add(
      '参考《中国居民膳食指南》：日常坚果建议每周 50–70 g（日均约 10 g），健身期结合个人能量需求控制在单次合理范围。',
    );

    return _buildResult(
      food: food,
      state: state,
      targets: targets,
      recommendedGrams: recommended,
      step: step,
      dailyReferenceGuidance:
          '全天脂肪参考约 ${targets.fatGrams.round()} g（膳食指南日常建议坚果每周 50–70 g，优先原味非油炸；以下为单次参考份量）。',
      explanations: explanations,
      limitations: limitations,
      isFallbackEstimate: isFallback,
    );
  }

  NutritionPortionResult _calculateLegume({
    required Food food,
    required FoodNutritionState state,
    required DailyNutritionTargets targets,
    required double step,
    required List<String> explanations,
    required List<String> limitations,
  }) {
    final double mealP = targets.mealProteinBudgetG;
    final double mealF = targets.mealFatBudgetG;
    final double mealC = targets.mealCarbBudgetG;
    final double mealE = targets.mealEnergyBudgetKcal;

    final bool isSoyProteinType =
        (state.proteinG ?? 0.0) >= 11.0 &&
        (state.proteinG ?? 0.0) >= (state.carbsG ?? 0.0);

    bool isFallback = false;
    double rawGrams;

    if (isSoyProteinType) {
      final double targetSingleP = (mealP * 0.55).clamp(11.0, 30.0);
      rawGrams = (targetSingleP / state.proteinG!) * 100.0;
      if (targets.goal == FitnessGoal.fatLoss &&
          state.fatG != null &&
          state.fatG! >= 7.0) {
        final double fatCap = (mealF * 0.55 / state.fatG!) * 100.0;
        rawGrams = math.min(rawGrams, fatCap);
      }
      explanations.add(
        '该食材属于高蛋白大豆/豆制品类型（每 100 g 含蛋白 ${state.proteinG!.toStringAsFixed(1)} g），'
        '按单餐蛋白预算（约 ${mealP.round()} g）的 55% 并结合脂肪预算动态估算。',
      );
    } else if ((state.carbsG != null && state.carbsG! >= 5.0) ||
        (state.energyKcal != null && state.energyKcal! > 0)) {
      final double carbShare = switch (targets.goal) {
        FitnessGoal.muscleGain => 0.32,
        FitnessGoal.maintenance => 0.27,
        FitnessGoal.fatLoss => 0.23,
      };
      final double energyShare = switch (targets.goal) {
        FitnessGoal.muscleGain => 0.26,
        FitnessGoal.maintenance => 0.22,
        FitnessGoal.fatLoss => 0.19,
      };
      final double byCarbs = (state.carbsG != null && state.carbsG! >= 5.0)
          ? (mealC * carbShare / state.carbsG!) * 100.0
          : (state.typicalServingMinG + state.typicalServingMaxG) / 2.0;
      final double byEnergy =
          (state.energyKcal != null && state.energyKcal! > 0)
          ? (mealE * energyShare / state.energyKcal!) * 100.0
          : byCarbs;
      rawGrams = byCarbs * 0.50 + byEnergy * 0.50;
      explanations.add(
        '该豆类同时富含复合碳水、膳食纤维与植物蛋白，结合你单餐碳水（约 ${mealC.round()} g）与单餐能量（约 ${mealE.round()} kcal）预算综合估算。',
      );
    } else {
      isFallback = true;
      rawGrams = (state.typicalServingMinG + state.typicalServingMaxG) / 2.0;
      limitations.add('蛋白质与碳水数据不足，已采用常见豆类单次参考范围。');
    }

    final double recommended = _roundAndClamp(
      rawGrams,
      state.typicalServingMinG,
      state.typicalServingMaxG,
      step: step,
    );

    explanations.add(
      '参考《中国居民膳食指南》：建议每日大豆及坚果 25–35 g（折干大豆），煮熟或制成的豆制品含水量高，对应克重自然更高。',
    );

    return _buildResult(
      food: food,
      state: state,
      targets: targets,
      recommendedGrams: recommended,
      step: step,
      dailyReferenceGuidance:
          '每日大豆参考建议：折合干大豆 25–35 g（全天蛋白参考约 ${targets.proteinGrams.round()} g；以下为单次参考份量）。',
      explanations: explanations,
      limitations: limitations,
      isFallbackEstimate: isFallback,
    );
  }

  NutritionPortionResult _calculateDairy({
    required Food food,
    required FoodNutritionState state,
    required DailyNutritionTargets targets,
    required double step,
    required List<String> explanations,
    required List<String> limitations,
  }) {
    final double mealP = targets.mealProteinBudgetG;
    final double mealF = targets.mealFatBudgetG;
    final double mealE = targets.mealEnergyBudgetKcal;

    final bool isConcentratedCheese =
        (state.energyKcal ?? 0.0) >= 200.0 || (state.fatG ?? 0.0) >= 12.0;
    final bool isHighProteinLowFatDairy =
        !isConcentratedCheese && (state.proteinG ?? 0.0) >= 9.0;

    bool isFallback = false;
    double rawGrams;

    if (isConcentratedCheese) {
      final double fatShare = switch (targets.goal) {
        FitnessGoal.muscleGain => 0.32,
        FitnessGoal.maintenance => 0.26,
        FitnessGoal.fatLoss => 0.20,
      };
      final double proteinShare = targets.goal == FitnessGoal.fatLoss
          ? 0.32
          : 0.28;
      final double byFat = (state.fatG != null && state.fatG! >= 5.0)
          ? (mealF * fatShare / state.fatG!) * 100.0
          : double.infinity;
      final double byProtein =
          (state.proteinG != null && state.proteinG! >= 5.0)
          ? (mealP * proteinShare / state.proteinG!) * 100.0
          : double.infinity;
      final double candidate = math.min(byFat, byProtein);
      rawGrams = candidate.isFinite
          ? candidate
          : (state.typicalServingMinG + state.typicalServingMaxG) / 2.0;
      explanations.add(
        '该奶酪属于浓缩高蛋白高脂乳制品，结合你单餐脂肪预算（约 ${mealF.round()} g）与蛋白预算（约 ${mealP.round()} g）取更平衡的份量上限。',
      );
    } else if (isHighProteinLowFatDairy) {
      final double proteinShare = switch (targets.goal) {
        FitnessGoal.fatLoss => 0.52,
        FitnessGoal.muscleGain => 0.48,
        FitnessGoal.maintenance => 0.44,
      };
      rawGrams = (mealP * proteinShare / state.proteinG!) * 100.0;
      explanations.add(
        '该乳制品属于高蛋白低脂型（每 100 g 含蛋白 ${state.proteinG!.toStringAsFixed(1)} g），'
        '按你单餐蛋白预算（约 ${mealP.round()} g）的 ${(proteinShare * 100).round()}% 动态换算。',
      );
    } else if (state.energyKcal != null && state.energyKcal! > 0) {
      final double energyShare = switch (targets.goal) {
        FitnessGoal.muscleGain => 0.18,
        FitnessGoal.maintenance => 0.15,
        FitnessGoal.fatLoss => 0.12,
      };
      final double dailyDairyGuide = switch (targets.goal) {
        FitnessGoal.muscleGain => 420.0,
        FitnessGoal.maintenance => 360.0,
        FitnessGoal.fatLoss => 300.0,
      };
      final double byGuide =
          dailyDairyGuide / math.max(1.5, targets.mealsPerDay * 0.55);
      final double byEnergy = (mealE * energyShare / state.energyKcal!) * 100.0;
      rawGrams = byGuide * 0.55 + byEnergy * 0.45;
      explanations.add(
        '结合《中国居民膳食指南》每日奶制品 300–500 g 建议与你单餐能量预算（约 ${mealE.round()} kcal）动态计算。',
      );
    } else {
      isFallback = true;
      rawGrams = (state.typicalServingMinG + state.typicalServingMaxG) / 2.0;
      limitations.add('乳制品能量与蛋白数据缺失，已采用常见单次参考范围。');
    }

    final double recommended = _roundAndClamp(
      rawGrams,
      state.typicalServingMinG,
      state.typicalServingMaxG,
      step: step,
    );

    return _buildResult(
      food: food,
      state: state,
      targets: targets,
      recommendedGrams: recommended,
      step: step,
      dailyReferenceGuidance:
          '每日奶及奶制品参考建议：相当于液态奶 300–500 g（全天蛋白参考约 ${targets.proteinGrams.round()} g；以下为单次参考份量）。',
      explanations: explanations,
      limitations: limitations,
      isFallbackEstimate: isFallback,
    );
  }

  NutritionPortionResult _calculateOther({
    required Food food,
    required FoodNutritionState state,
    required DailyNutritionTargets targets,
    required double step,
    required List<String> explanations,
    required List<String> limitations,
    required bool isOilLikeOther,
  }) {
    final double mealF = targets.mealFatBudgetG;
    final double mealE = targets.mealEnergyBudgetKcal;

    bool isFallback = false;
    double rawGrams;
    String dailyGuide;

    if (isOilLikeOther && state.fatG != null && state.fatG! > 0) {
      final double fatShare = switch (targets.goal) {
        FitnessGoal.muscleGain => 0.46,
        FitnessGoal.maintenance => 0.38,
        FitnessGoal.fatLoss => 0.28,
      };
      rawGrams = (mealF * fatShare / state.fatG!) * 100.0;
      explanations.add(
        '该食材为纯烹调/凉拌用油脂（每 100 g 含脂肪 ${state.fatG!.toStringAsFixed(0)} g），'
        '按你单餐脂肪预算（约 ${mealF.round()} g）的 ${(fatShare * 100).round()}% 动态换算单次控油克重。',
      );
      dailyGuide =
          '全天脂肪参考约 ${targets.fatGrams.round()} g（《中国居民膳食指南》建议每日烹调油 25–30 g；以下为单次用油参考量）。';
    } else if (state.energyKcal != null && state.energyKcal! > 0) {
      final double energyShare = switch (targets.goal) {
        FitnessGoal.muscleGain => 0.032,
        FitnessGoal.maintenance => 0.028,
        FitnessGoal.fatLoss => 0.022,
      };
      rawGrams = (mealE * energyShare / state.energyKcal!) * 100.0;
      explanations.add(
        '结合你单餐能量预算（约 ${mealE.round()} kcal）与目标「${targets.goal.label}」，在风味调味与膳食纤维耐受上限 '
        '${NumberFormatters.formatGramsRange(state.typicalServingMinG, state.typicalServingMaxG)} 内动态换算。',
      );
      dailyGuide =
          '全天能量参考约 ${targets.targetEnergyKcal.round()} kcal；本食材适合作为饮品、燕麦或酸奶的天然风味与营养搭配。';
    } else {
      isFallback = true;
      rawGrams = (state.typicalServingMinG + state.typicalServingMaxG) / 2.0;
      limitations.add('该食材核心营养数据缺失，已回退至经核验的常见单次参考范围。');
      explanations.add('采用食材核验的常见单次食用量中位参考值。');
      dailyGuide = _dailyGuidanceForGroup(food.portionGroup, targets);
    }

    final double recommended = _roundAndClamp(
      rawGrams,
      state.typicalServingMinG,
      state.typicalServingMaxG,
      step: step,
    );

    return _buildResult(
      food: food,
      state: state,
      targets: targets,
      recommendedGrams: recommended,
      step: step,
      dailyReferenceGuidance: dailyGuide,
      explanations: explanations,
      limitations: limitations,
      isFallbackEstimate: isFallback,
      isOilLikeOther: isOilLikeOther,
    );
  }

  NutritionPortionResult _buildResult({
    required Food food,
    required FoodNutritionState state,
    required DailyNutritionTargets targets,
    required double recommendedGrams,
    required double step,
    required String dailyReferenceGuidance,
    required List<String> explanations,
    required List<String> limitations,
    required bool isFallbackEstimate,
    bool isHighFatProtein = false,
    bool isAvocadoLikeFruit = false,
    bool isOilLikeOther = false,
  }) {
    final double minRange = _roundAndClamp(
      recommendedGrams * 0.88,
      state.typicalServingMinG,
      recommendedGrams,
      step: step,
    );
    final double maxRange = _roundAndClamp(
      recommendedGrams * 1.12,
      recommendedGrams,
      state.typicalServingMaxG,
      step: step,
    );
    final String rangeText = NumberFormatters.formatGramsRange(
      minRange,
      maxRange,
    );

    final NutritionAmount estimatedNutrients = state.scaledForGrams(
      recommendedGrams,
    );
    final PersonalizedFoodGuidance guidance = guidanceGenerator.generate(
      food: food,
      state: state,
      dailyTargets: targets,
      recommendedGrams: recommendedGrams,
      estimatedNutrients: estimatedNutrients,
      isHighFatProtein: isHighFatProtein,
      isAvocadoLikeFruit: isAvocadoLikeFruit,
      isOilLikeOther: isOilLikeOther,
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
      estimatedNutrients: estimatedNutrients,
      dailyTargets: targets,
      guidance: guidance,
      conservativeReasons: targets.conservativeReasons,
    );
  }

  List<String> _buildSafetyNotices({
    required UserProfile profile,
    required double clampedWeight,
    required double clampedHeight,
    required int clampedMeals,
    required int clampedWorkouts,
    required double bmi,
    required bool useAdjustedWeight,
    required double refWeight,
    required List<ConservativeModeReason> conservativeReasons,
    required bool usesNeutralSex,
    required bool lowBmiDeficitProtection,
  }) {
    final List<String> notices = <String>[];

    if (profile.weightKg != clampedWeight ||
        profile.heightCm != clampedHeight ||
        profile.mealsPerDay != clampedMeals ||
        profile.weeklyWorkouts != clampedWorkouts) {
      notices.add(
        '部分个人资料超出常规成年人参考范围，已自动按安全边界校准（体重 '
        '${clampedWeight.toStringAsFixed(0)} kg、身高 ${clampedHeight.toStringAsFixed(0)} cm、'
        '每日 $clampedMeals 餐、每周训练 $clampedWorkouts 次）。',
      );
    }

    if (usesNeutralSex) {
      notices.add(
        '尚未填写性别，当前基础代谢（BMR）与每日热量采用男女中性保守估算（未擅自假设为男或女）；'
        '在「我的」中补充性别后可获得更贴合的每日营养目标。',
      );
    }

    for (final ConservativeModeReason reason in conservativeReasons) {
      switch (reason) {
        case ConservativeModeReason.minorAge:
          notices.add(
            '当前年龄为 ${profile.age} 岁（未满 $minAdultAge 岁），处于生长发育期：已自动启用保守参考模式，'
            '不套用成年人减脂热量缺口或强化健身系数，具体饮食请咨询儿科医生或注册营养师。',
          );
        case ConservativeModeReason.olderAdultAge:
          notices.add(
            '当前年龄为 ${profile.age} 岁（高于 $maxAdultAge 岁）：已自动启用高龄温和保守参考模式，'
            '采用温和蛋白质基线与均衡能量建议，具体方案请结合体检情况咨询医生或注册营养师。',
          );
        case ConservativeModeReason.pregnantOrLactating:
          notices.add(
            '你已开启「孕期或哺乳期」营养保护：已切换为保守参考模式，不提供减脂缺口或激进健身份量，'
            '孕哺期具体热量与营养需求请遵从产科医生或注册营养师指导。',
          );
        case ConservativeModeReason.medicalDietaryRestriction:
          notices.add(
            '你已开启「慢性病或医嘱饮食需求」保护：已切换为保守参考模式，仅提供温和常规份量，'
            '请严格遵从主治医生或临床营养师的个体化医嘱。',
          );
        case ConservativeModeReason.manualSpecialPopulation:
          notices.add(
            '你在「我的」中手动开启了特殊人群保守开关：当前采用温和保守份量而非健身动态系数；'
            '如你属于健康成年人且为误触开启，可前往「我的 → 安全与特殊人群保护」关闭。',
          );
        case ConservativeModeReason.severeUnderweight:
          notices.add(
            '当前体重相对身高明显偏低（BMI 约 ${bmi.toStringAsFixed(1)}）：已自动启用保守保护模式，'
            '禁止生成减脂热量缺口，建议关注营养充足并必要时咨询医生或注册营养师。',
          );
        case ConservativeModeReason.severeObesity:
          notices.add(
            '当前体重基数明显偏高（BMI 约 ${bmi.toStringAsFixed(1)}）：已自动启用保守保护模式并采用校准参考体重'
            '（约 ${refWeight.toStringAsFixed(1)} kg）估算，避免过度放大蛋白目标或采取极端节食，建议在专业指导下循序调整。',
          );
      }
    }

    if (lowBmiDeficitProtection && !conservativeReasons.contains(
      ConservativeModeReason.severeUnderweight,
    )) {
      notices.add(
        '当前 BMI 约 ${bmi.toStringAsFixed(1)}（略偏轻），不建议在减脂模式下制造明显热量缺口，已自动保持在能量平衡范围并注重营养均衡。',
      );
    }

    if (useAdjustedWeight &&
        !conservativeReasons.contains(ConservativeModeReason.severeObesity)) {
      notices.add(
        '当前 BMI 约 ${bmi.toStringAsFixed(1)}，蛋白质与宏量参考已自动采用校准体重（约 ${refWeight.toStringAsFixed(1)} kg）以避免按总体重高估摄入量。',
      );
    }

    return notices;
  }

  String _buildDailyStrategySummary({
    required FitnessGoal goal,
    required bool isConservative,
    required bool usesNeutralSex,
    required bool lowBmiDeficitProtection,
    required double targetEnergy,
    required double tdee,
  }) {
    if (isConservative) {
      return '保守温和参考模式：以安全能量平衡与温和单次份量为主，不采用强化增肌或激进减脂系数。';
    }
    final int delta = (targetEnergy - tdee).round();
    final String sexSuffix = usesNeutralSex ? '（未填性别，已采用中性保守估算）' : '';
    return switch (goal) {
      FitnessGoal.muscleGain =>
        '增肌策略：在 TDEE 基础上温和盈余 +${delta.abs()} kcal，优先保障优质蛋白与训练供能碳水$sexSuffix。',
      FitnessGoal.fatLoss =>
        lowBmiDeficitProtection
            ? '减脂保护策略：因 BMI 偏轻已保持能量平衡，优先维持高蛋白与充足营养$sexSuffix。'
            : '减脂策略：制造温和热量缺口 -${delta.abs()} kcal，上调蛋白比例护住瘦体重，同时保住基础脂肪与碳水底线$sexSuffix。',
      FitnessGoal.maintenance =>
        '维持健康策略：以能量收支平衡为基础，均衡分配蛋白、脂肪与碳水，重在食材多样性与长期可持续$sexSuffix。',
    };
  }

  double _roundingStepForState(FoodNutritionState state) {
    if (state.typicalServingMaxG <= 20.0) return 1.0;
    if (state.typicalServingMaxG <= 30.0) return 2.0;
    return 5.0;
  }

  double _roundAndClamp(
    double value,
    double minVal,
    double maxVal, {
    double step = 5.0,
  }) {
    final double safeMin = math.min(minVal, maxVal);
    final double safeMax = math.max(minVal, maxVal);
    if (!value.isFinite) {
      return (safeMin + safeMax) / 2.0;
    }
    final double clamped = value.clamp(safeMin, safeMax);
    final double rounded = NumberFormatters.roundToStep(clamped, step);
    return rounded.clamp(safeMin, safeMax);
  }

  String _dailyGuidanceForGroup(
    PortionGroup group,
    DailyNutritionTargets targets,
  ) {
    return switch (group) {
      PortionGroup.highProtein =>
        '全天优质蛋白参考约 ${targets.proteinGrams.round()} g（分散到各餐摄入，以下仅为单次单食材参考）。',
      PortionGroup.staple =>
        '全天碳水参考约 ${targets.carbsGrams.round()} g（《中国居民膳食指南》建议每日谷类 200–300 g 干重与薯类 50–100 g）。',
      PortionGroup.vegetable => '《中国居民膳食指南》建议成年人每日摄入新鲜蔬菜 300–500 g。',
      PortionGroup.fruit => '《中国居民膳食指南》建议成年人每日摄入新鲜水果 200–350 g（可食部）。',
      PortionGroup.nutSeed =>
        '全天脂肪参考约 ${targets.fatGrams.round()} g（《中国居民膳食指南》建议每周坚果 50–70 g，日均约 10 g）。',
      PortionGroup.legume => '《中国居民膳食指南》建议每日大豆及坚果 25–35 g（折干豆）。',
      PortionGroup.dairy => '《中国居民膳食指南》建议每日奶及奶制品相当于液态奶 300–500 g。',
      PortionGroup.other =>
        '全天参考能量约 ${targets.targetEnergyKcal.round()} kcal；请结合整体膳食多样化安排适量食用。',
    };
  }
}
