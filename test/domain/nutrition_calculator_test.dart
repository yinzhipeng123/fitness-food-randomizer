import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:what_to_eat_today/core/constants/app_constants.dart';
import 'package:what_to_eat_today/core/utils/number_formatters.dart';
import 'package:what_to_eat_today/domain/entities/daily_nutrition_targets.dart';
import 'package:what_to_eat_today/domain/entities/food.dart';
import 'package:what_to_eat_today/domain/entities/food_nutrition_state.dart';
import 'package:what_to_eat_today/domain/entities/nutrition_portion_result.dart';
import 'package:what_to_eat_today/domain/entities/user_profile.dart';
import 'package:what_to_eat_today/domain/services/nutrition_calculator.dart';

List<Food> _loadAll100VerifiedFoods() {
  final Map<String, dynamic> decoded =
      jsonDecode(File(AppConstants.seedAssetPath).readAsStringSync())
          as Map<String, dynamic>;
  return (decoded['foods'] as List<dynamic>)
      .map((dynamic e) => Food.fromJson(e as Map<String, dynamic>))
      .toList(growable: false);
}

Food _foodById(List<Food> foods, String id) =>
    foods.firstWhere((Food f) => f.id == id);

void main() {
  const NutritionCalculator calculator = NutritionCalculator();
  late List<Food> all100Foods;

  setUpAll(() {
    all100Foods = _loadAll100VerifiedFoods();
    expect(all100Foods.length, 100);
  });

  group('Unified NutritionCalculator [T4.2-NUTRITION-01]', () {
    test('1. switching muscleGain / fatLoss / maintenance updates daily energy and macro targets coherently', () {
      const UserProfile base = UserProfile(
        weightKg: 68,
        heightCm: 172,
        age: 28,
        sex: BiologicalSex.male,
        weeklyWorkouts: 3,
        activityLevel: ActivityLevel.moderate,
        mealsPerDay: 3,
      );

      final DailyNutritionTargets muscle = calculator.calculateDailyTargets(
        base.copyWith(fitnessGoal: FitnessGoal.muscleGain),
      );
      final DailyNutritionTargets maintenance = calculator.calculateDailyTargets(
        base.copyWith(fitnessGoal: FitnessGoal.maintenance),
      );
      final DailyNutritionTargets fatLoss = calculator.calculateDailyTargets(
        base.copyWith(fitnessGoal: FitnessGoal.fatLoss),
      );

      // Same BMR & TDEE for the same body, distinct target energy across 3 goals
      expect(muscle.bmrKcal, closeTo(maintenance.bmrKcal, 0.01));
      expect(muscle.tdeeKcal, closeTo(fatLoss.tdeeKcal, 0.01));
      expect(muscle.targetEnergyKcal, greaterThan(maintenance.targetEnergyKcal));
      expect(maintenance.targetEnergyKcal, greaterThan(fatLoss.targetEnergyKcal));

      // Fat-loss protects lean mass with highest protein; muscleGain > maintenance
      expect(fatLoss.proteinGrams, greaterThan(muscle.proteinGrams));
      expect(muscle.proteinGrams, greaterThan(maintenance.proteinGrams));

      // Carbs fuel muscle gain surplus > maintenance > fatLoss (while staying safe >= 100g)
      expect(muscle.carbsGrams, greaterThan(maintenance.carbsGrams));
      expect(maintenance.carbsGrams, greaterThan(fatLoss.carbsGrams));
      expect(fatLoss.carbsGrams, greaterThanOrEqualTo(100.0));

      // Fat remains above hormone-protection floor (0.65 g/kg) in all goals
      expect(fatLoss.fatGrams, greaterThanOrEqualTo(68 * 0.65));
      expect(muscle.fatGrams, greaterThan(fatLoss.fatGrams));

      // Macro calories reconcile closely to targetEnergyKcal
      for (final DailyNutritionTargets t in <DailyNutritionTargets>[
        muscle,
        maintenance,
        fatLoss,
      ]) {
        final double macroKcal =
            t.proteinGrams * 4.0 + t.fatGrams * 9.0 + t.carbsGrams * 4.0;
        expect(macroKcal, closeTo(t.targetEnergyKcal, 5.0));
        expect(t.isConservativeMode, isFalse);
        expect(t.conservativeReasons, isEmpty);
      }
    });

    test('2 & 3. pork tenderloin and key foods generate genuinely distinct portions and goal-driven copy across 3 goals', () {
      const UserProfile adult28 = UserProfile(
        weightKg: 68,
        heightCm: 172,
        age: 28,
        sex: BiologicalSex.male,
        weeklyWorkouts: 3,
        activityLevel: ActivityLevel.moderate,
        mealsPerDay: 3,
      );

      final Food pork = _foodById(all100Foods, 'food_pork_tenderloin');
      final NutritionPortionResult porkMuscle = calculator.calculate(
        food: pork,
        profile: adult28.copyWith(fitnessGoal: FitnessGoal.muscleGain),
      );
      final NutritionPortionResult porkMaintenance = calculator.calculate(
        food: pork,
        profile: adult28.copyWith(fitnessGoal: FitnessGoal.maintenance),
      );
      final NutritionPortionResult porkFatLoss = calculator.calculate(
        food: pork,
        profile: adult28.copyWith(fitnessGoal: FitnessGoal.fatLoss),
      );

      // Lean pork tenderloin scales dynamically from real protein targets: fatLoss > muscleGain > maintenance
      expect(porkFatLoss.recommendedGrams, greaterThan(porkMuscle.recommendedGrams));
      expect(porkMuscle.recommendedGrams, greaterThan(porkMaintenance.recommendedGrams));

      // 28yo healthy adult MUST NOT trigger conservative or age-range warning!
      for (final NutritionPortionResult res in <NutritionPortionResult>[
        porkMuscle,
        porkMaintenance,
        porkFatLoss,
      ]) {
        expect(res.conservativeReasons, isEmpty);
        expect(res.dailyTargets.isConservativeMode, isFalse);
        expect(
          res.limitations.any(
            (String s) => s.contains('特殊人群') || s.contains('18–65'),
          ),
          isFalse,
        );
      }

      // Copy must be genuinely distinct across all 3 goals (not mere title swap)
      expect(
        porkMuscle.guidance.whyRecommended,
        isNot(porkFatLoss.guidance.whyRecommended),
      );
      expect(
        porkMuscle.guidance.bodyBenefits,
        isNot(porkFatLoss.guidance.bodyBenefits),
      );
      expect(
        porkMuscle.guidance.goalFitnessValue,
        isNot(porkFatLoss.guidance.goalFitnessValue),
      );
      expect(
        porkMaintenance.guidance.goalFitnessValue,
        isNot(porkMuscle.guidance.goalFitnessValue),
      );
      expect(porkMuscle.guidance.goalFitnessValue, contains('增肌'));
      expect(porkFatLoss.guidance.goalFitnessValue, contains('减脂'));
      expect(porkMaintenance.guidance.goalFitnessValue, contains('维持健康'));

      // Fatty fish (salmon) naturally moderates portion in fatLoss due to real fat budget
      final Food salmon = _foodById(all100Foods, 'food_salmon');
      final NutritionPortionResult salmonMuscle = calculator.calculate(
        food: salmon,
        profile: adult28.copyWith(fitnessGoal: FitnessGoal.muscleGain),
      );
      final NutritionPortionResult salmonFatLoss = calculator.calculate(
        food: salmon,
        profile: adult28.copyWith(fitnessGoal: FitnessGoal.fatLoss),
      );
      expect(salmonMuscle.recommendedGrams, greaterThan(salmonFatLoss.recommendedGrams));

      // Staple, vegetable, nut, avocado, olive oil all dynamically respond to goals
      final Food oats = _foodById(all100Foods, 'food_oats');
      final Food broccoli = _foodById(all100Foods, 'food_broccoli');
      final Food walnut = _foodById(all100Foods, 'food_walnut');
      final Food avocado = _foodById(all100Foods, 'food_avocado');
      final Food oliveOil = _foodById(all100Foods, 'food_extra_virgin_olive_oil');

      expect(
        calculator
            .calculate(
              food: oats,
              profile: adult28.copyWith(fitnessGoal: FitnessGoal.muscleGain),
            )
            .recommendedGrams,
        greaterThan(
          calculator
              .calculate(
                food: oats,
                profile: adult28.copyWith(fitnessGoal: FitnessGoal.fatLoss),
              )
              .recommendedGrams,
        ),
      );
      expect(
        calculator
            .calculate(
              food: broccoli,
              profile: adult28.copyWith(fitnessGoal: FitnessGoal.fatLoss),
            )
            .recommendedGrams,
        greaterThan(
          calculator
              .calculate(
                food: broccoli,
                profile: adult28.copyWith(fitnessGoal: FitnessGoal.muscleGain),
              )
              .recommendedGrams,
        ),
      );
      expect(
        calculator
            .calculate(
              food: walnut,
              profile: adult28.copyWith(fitnessGoal: FitnessGoal.muscleGain),
            )
            .recommendedGrams,
        greaterThan(
          calculator
              .calculate(
                food: walnut,
                profile: adult28.copyWith(fitnessGoal: FitnessGoal.fatLoss),
              )
              .recommendedGrams,
        ),
      );
      expect(
        calculator
            .calculate(
              food: avocado,
              profile: adult28.copyWith(fitnessGoal: FitnessGoal.muscleGain),
            )
            .recommendedGrams,
        greaterThan(
          calculator
              .calculate(
                food: avocado,
                profile: adult28.copyWith(fitnessGoal: FitnessGoal.fatLoss),
              )
              .recommendedGrams,
        ),
      );
      expect(
        calculator
            .calculate(
              food: oliveOil,
              profile: adult28.copyWith(fitnessGoal: FitnessGoal.muscleGain),
            )
            .recommendedGrams,
        greaterThan(
          calculator
              .calculate(
                food: oliveOil,
                profile: adult28.copyWith(fitnessGoal: FitnessGoal.fatLoss),
              )
              .recommendedGrams,
        ),
      );
    });

    test('4. changing body weight recalculates daily targets and food portions', () {
      final Food chicken = _foodById(all100Foods, 'food_chicken_breast');
      final Food brownRice = _foodById(all100Foods, 'food_brown_rice');

      const UserProfile lightUser = UserProfile(
        weightKg: 54,
        heightCm: 168,
        age: 28,
        sex: BiologicalSex.male,
        fitnessGoal: FitnessGoal.muscleGain,
        weeklyWorkouts: 4,
        mealsPerDay: 3,
      );
      const UserProfile heavyUser = UserProfile(
        weightKg: 86,
        heightCm: 178,
        age: 28,
        sex: BiologicalSex.male,
        fitnessGoal: FitnessGoal.muscleGain,
        weeklyWorkouts: 4,
        mealsPerDay: 3,
      );

      final DailyNutritionTargets lightTargets = calculator.calculateDailyTargets(
        lightUser,
      );
      final DailyNutritionTargets heavyTargets = calculator.calculateDailyTargets(
        heavyUser,
      );

      expect(heavyTargets.bmrKcal, greaterThan(lightTargets.bmrKcal));
      expect(heavyTargets.tdeeKcal, greaterThan(lightTargets.tdeeKcal));
      expect(heavyTargets.proteinGrams, greaterThan(lightTargets.proteinGrams));
      expect(heavyTargets.fatGrams, greaterThan(lightTargets.fatGrams));
      expect(heavyTargets.carbsGrams, greaterThan(lightTargets.carbsGrams));

      expect(
        calculator.calculate(food: chicken, profile: heavyUser).recommendedGrams,
        greaterThan(
          calculator.calculate(food: chicken, profile: lightUser).recommendedGrams,
        ),
      );
      expect(
        calculator
            .calculate(food: brownRice, profile: heavyUser)
            .recommendedGrams,
        greaterThan(
          calculator
              .calculate(food: brownRice, profile: lightUser)
              .recommendedGrams,
        ),
      );
    });

    test('5. changing height, age, biological sex, activity level, and weekly workouts updates targets and portions', () {
      const UserProfile base = UserProfile(
        weightKg: 68,
        heightCm: 172,
        age: 28,
        sex: BiologicalSex.male,
        fitnessGoal: FitnessGoal.maintenance,
        weeklyWorkouts: 3,
        activityLevel: ActivityLevel.moderate,
        mealsPerDay: 3,
      );

      final Food oats = _foodById(all100Foods, 'food_oats');
      final Food chicken = _foodById(all100Foods, 'food_chicken_breast');

      // Height: taller -> higher BMR & TDEE -> larger staple portion
      final DailyNutritionTargets shorter = calculator.calculateDailyTargets(
        base.copyWith(heightCm: 160),
      );
      final DailyNutritionTargets taller = calculator.calculateDailyTargets(
        base.copyWith(heightCm: 188),
      );
      expect(taller.bmrKcal, greaterThan(shorter.bmrKcal));
      expect(taller.tdeeKcal, greaterThan(shorter.tdeeKcal));
      expect(
        calculator
            .calculate(food: oats, profile: base.copyWith(heightCm: 188))
            .recommendedGrams,
        greaterThanOrEqualTo(
          calculator
              .calculate(food: oats, profile: base.copyWith(heightCm: 160))
              .recommendedGrams,
        ),
      );

      // Age: older (within 18–65) -> lower BMR & TDEE
      final DailyNutritionTargets age22 = calculator.calculateDailyTargets(
        base.copyWith(age: 22),
      );
      final DailyNutritionTargets age58 = calculator.calculateDailyTargets(
        base.copyWith(age: 58),
      );
      expect(age22.bmrKcal, greaterThan(age58.bmrKcal));
      expect(age22.tdeeKcal, greaterThan(age58.tdeeKcal));
      expect(age22.targetEnergyKcal, greaterThan(age58.targetEnergyKcal));

      // Biological sex: male > unspecified > female for BMR & TDEE
      final DailyNutritionTargets male = calculator.calculateDailyTargets(
        base.copyWith(sex: BiologicalSex.male),
      );
      final DailyNutritionTargets neutral = calculator.calculateDailyTargets(
        base.copyWith(sex: BiologicalSex.unspecified),
      );
      final DailyNutritionTargets female = calculator.calculateDailyTargets(
        base.copyWith(sex: BiologicalSex.female),
      );
      expect(male.bmrKcal, closeTo(female.bmrKcal + 166.0, 0.1));
      expect(male.bmrKcal, greaterThan(neutral.bmrKcal));
      expect(neutral.bmrKcal, greaterThan(female.bmrKcal));
      expect(male.proteinGrams, greaterThan(female.proteinGrams));
      expect(neutral.usesNeutralSexEstimate, isTrue);
      expect(neutral.missingProfileFields, contains('性别'));
      expect(male.usesNeutralSexEstimate, isFalse);

      // Activity level: active > moderate > light > sedentary
      final DailyNutritionTargets sedentary = calculator.calculateDailyTargets(
        base.copyWith(activityLevel: ActivityLevel.sedentary),
      );
      final DailyNutritionTargets active = calculator.calculateDailyTargets(
        base.copyWith(activityLevel: ActivityLevel.active),
      );
      expect(active.tdeeKcal, greaterThan(sedentary.tdeeKcal));
      expect(
        calculator
            .calculate(
              food: oats,
              profile: base.copyWith(activityLevel: ActivityLevel.active),
            )
            .recommendedGrams,
        greaterThan(
          calculator
              .calculate(
                food: oats,
                profile: base.copyWith(activityLevel: ActivityLevel.sedentary),
              )
              .recommendedGrams,
        ),
      );

      // Weekly workouts: smooth continuous increase from 0 to 6 sessions/week
      final DailyNutritionTargets wo0 = calculator.calculateDailyTargets(
        base.copyWith(weeklyWorkouts: 0, fitnessGoal: FitnessGoal.muscleGain),
      );
      final DailyNutritionTargets wo6 = calculator.calculateDailyTargets(
        base.copyWith(weeklyWorkouts: 6, fitnessGoal: FitnessGoal.muscleGain),
      );
      expect(wo6.tdeeKcal, greaterThan(wo0.tdeeKcal));
      expect(wo6.proteinGrams, greaterThan(wo0.proteinGrams));
      expect(
        calculator
            .calculate(
              food: chicken,
              profile: base.copyWith(
                weeklyWorkouts: 6,
                fitnessGoal: FitnessGoal.muscleGain,
              ),
            )
            .recommendedGrams,
        greaterThan(
          calculator
              .calculate(
                food: chicken,
                profile: base.copyWith(
                  weeklyWorkouts: 0,
                  fitnessGoal: FitnessGoal.muscleGain,
                ),
              )
              .recommendedGrams,
        ),
      );
    });

    test('6. changing mealsPerDay adjusts per-serving reference portions accurately', () {
      const UserProfile base = UserProfile(
        weightKg: 75,
        heightCm: 176,
        age: 29,
        sex: BiologicalSex.male,
        fitnessGoal: FitnessGoal.muscleGain,
        weeklyWorkouts: 4,
        activityLevel: ActivityLevel.moderate,
      );

      final Food chicken = _foodById(all100Foods, 'food_chicken_breast');
      final Food oats = _foodById(all100Foods, 'food_oats');
      final Food oliveOil = _foodById(all100Foods, 'food_extra_virgin_olive_oil');

      final NutritionPortionResult chicken3 = calculator.calculate(
        food: chicken,
        profile: base.copyWith(mealsPerDay: 3),
      );
      final NutritionPortionResult chicken5 = calculator.calculate(
        food: chicken,
        profile: base.copyWith(mealsPerDay: 5),
      );
      expect(chicken3.recommendedGrams, greaterThan(chicken5.recommendedGrams));

      final NutritionPortionResult oats2 = calculator.calculate(
        food: oats,
        profile: base.copyWith(mealsPerDay: 2),
      );
      final NutritionPortionResult oats5 = calculator.calculate(
        food: oats,
        profile: base.copyWith(mealsPerDay: 5),
      );
      expect(oats2.recommendedGrams, greaterThan(oats5.recommendedGrams));

      final NutritionPortionResult oil2 = calculator.calculate(
        food: oliveOil,
        profile: base.copyWith(mealsPerDay: 2),
      );
      final NutritionPortionResult oil5 = calculator.calculate(
        food: oliveOil,
        profile: base.copyWith(mealsPerDay: 5),
      );
      expect(oil2.recommendedGrams, greaterThan(oil5.recommendedGrams));
    });

    test('7. raw/cooked and dry/cooked weight conversions are exact and reversible across all multi-state foods', () {
      final Food chicken = _foodById(all100Foods, 'food_chicken_breast');
      final FoodNutritionState raw = chicken.stateByCode('raw');
      final FoodNutritionState cooked = chicken.stateByCode('cooked');

      expect(
        calculator.convertWeight(160, from: raw, to: cooked),
        closeTo(120.0, 0.01),
      );
      expect(
        calculator.convertWeight(120, from: cooked, to: raw),
        closeTo(160.0, 0.01),
      );
      expect(calculator.convertWeight(0, from: raw, to: cooked), 0.0);
      expect(calculator.convertWeight(-50, from: raw, to: cooked), 0.0);
      expect(calculator.convertWeight(double.nan, from: raw, to: cooked), 0.0);
      expect(
        calculator.convertWeight(double.infinity, from: raw, to: cooked),
        0.0,
      );

      // Verify reversibility across every multi-state food in the 100-food catalog
      int multiCount = 0;
      for (final Food food in all100Foods) {
        if (food.states.length < 2) continue;
        multiCount++;
        final FoodNutritionState a = food.states[0];
        final FoodNutritionState b = food.states[1];
        final double converted = calculator.convertWeight(150.0, from: a, to: b);
        final double back = calculator.convertWeight(converted, from: b, to: a);
        expect(converted.isFinite && converted > 0, isTrue);
        expect(back, closeTo(150.0, 0.01));
      }
      expect(multiCount, greaterThanOrEqualTo(50));

      // Verify cooked state calculation scales cooked-state nutrients accurately
      final NutritionPortionResult porkCooked = calculator.calculate(
        food: _foodById(all100Foods, 'food_pork_tenderloin'),
        profile: const UserProfile(
          weightKg: 70,
          heightCm: 175,
          age: 28,
          sex: BiologicalSex.male,
          fitnessGoal: FitnessGoal.muscleGain,
        ),
        stateCode: 'cooked',
      );
      expect(porkCooked.weightBasisLabel, '熟重');
      expect(
        porkCooked.estimatedNutrients.proteinG,
        closeTo(porkCooked.recommendedGrams * 26.2 / 100.0, 0.05),
      );
    });

    test('8. special population and incomplete profile protection triggers accurately without false positives on healthy adults', () {
      final Food pork = _foodById(all100Foods, 'food_pork_tenderloin');

      // (a) Healthy 28yo adult -> ZERO conservative triggers
      const UserProfile healthy28 = UserProfile(
        weightKg: 68,
        heightCm: 172,
        age: 28,
        sex: BiologicalSex.male,
        fitnessGoal: FitnessGoal.fatLoss,
      );
      final NutritionPortionResult healthyRes = calculator.calculate(
        food: pork,
        profile: healthy28,
      );
      expect(healthyRes.dailyTargets.isConservativeMode, isFalse);
      expect(healthyRes.conservativeReasons, isEmpty);
      expect(healthyRes.limitations, isEmpty);

      // (b) 28yo with unspecified sex -> NOT special population, but explicit neutral-sex notice
      final NutritionPortionResult noSexRes = calculator.calculate(
        food: pork,
        profile: healthy28.copyWith(sex: BiologicalSex.unspecified),
      );
      expect(noSexRes.dailyTargets.isConservativeMode, isFalse);
      expect(noSexRes.dailyTargets.usesNeutralSexEstimate, isTrue);
      expect(
        noSexRes.limitations.any((String s) => s.contains('尚未填写性别')),
        isTrue,
      );
      expect(
        noSexRes.limitations.any((String s) => s.contains('18–65')),
        isFalse,
      );

      // (c) Legacy manual switch on 28yo -> reports manual switch, NOT misleading age-range warning!
      final NutritionPortionResult legacySwitch28 = calculator.calculate(
        food: pork,
        profile: healthy28.copyWith(isSpecialPopulation: true),
      );
      expect(
        legacySwitch28.conservativeReasons,
        <ConservativeModeReason>[ConservativeModeReason.manualSpecialPopulation],
      );
      expect(
        legacySwitch28.limitations.any((String s) => s.contains('手动开启')),
        isTrue,
      );
      expect(
        legacySwitch28.limitations.any((String s) => s.contains('18–65')),
        isFalse,
      );

      // (d) Minor (age 16) -> minorAge trigger, no fat-loss deficit
      final NutritionPortionResult minorRes = calculator.calculate(
        food: pork,
        profile: healthy28.copyWith(age: 16, fitnessGoal: FitnessGoal.fatLoss),
      );
      expect(minorRes.conservativeReasons, contains(ConservativeModeReason.minorAge));
      expect(minorRes.isFallbackEstimate, isTrue);
      expect(
        minorRes.dailyTargets.targetEnergyKcal,
        greaterThanOrEqualTo(minorRes.dailyTargets.tdeeKcal),
      );

      // (e) Older adult (age 70) -> olderAdultAge trigger
      final NutritionPortionResult seniorRes = calculator.calculate(
        food: pork,
        profile: healthy28.copyWith(age: 70),
      );
      expect(
        seniorRes.conservativeReasons,
        contains(ConservativeModeReason.olderAdultAge),
      );
      expect(seniorRes.isFallbackEstimate, isTrue);

      // (f) Pregnant or lactating -> pregnantOrLactating trigger, no fat-loss deficit
      final NutritionPortionResult pregnantRes = calculator.calculate(
        food: pork,
        profile: healthy28.copyWith(
          sex: BiologicalSex.female,
          weightKg: 58,
          heightCm: 164,
          isPregnantOrLactating: true,
          fitnessGoal: FitnessGoal.fatLoss,
        ),
      );
      expect(
        pregnantRes.conservativeReasons,
        contains(ConservativeModeReason.pregnantOrLactating),
      );
      expect(
        pregnantRes.dailyTargets.targetEnergyKcal,
        greaterThanOrEqualTo(pregnantRes.dailyTargets.tdeeKcal),
      );

      // (g) Severe underweight (BMI < 17.5: 46kg / 172cm = BMI 15.5) -> severeUnderweight trigger, no deficit
      final NutritionPortionResult underweightRes = calculator.calculate(
        food: pork,
        profile: healthy28.copyWith(
          weightKg: 46,
          heightCm: 172,
          fitnessGoal: FitnessGoal.fatLoss,
        ),
      );
      expect(
        underweightRes.conservativeReasons,
        contains(ConservativeModeReason.severeUnderweight),
      );
      expect(
        underweightRes.dailyTargets.targetEnergyKcal,
        greaterThanOrEqualTo(underweightRes.dailyTargets.tdeeKcal),
      );

      // (h) Severe obesity (BMI >= 32.0: 112kg / 172cm = BMI 37.9) -> severeObesity + AdjBW
      final NutritionPortionResult obesityRes = calculator.calculate(
        food: pork,
        profile: healthy28.copyWith(
          weightKg: 112,
          heightCm: 172,
          fitnessGoal: FitnessGoal.fatLoss,
        ),
      );
      expect(
        obesityRes.conservativeReasons,
        contains(ConservativeModeReason.severeObesity),
      );
      expect(obesityRes.dailyTargets.usedAdjustedBodyWeight, isTrue);
      expect(obesityRes.dailyTargets.macroReferenceWeightKg, lessThan(112.0));
      expect(obesityRes.dailyTargets.targetEnergyKcal, greaterThanOrEqualTo(1500.0));

      // (i) Mild underweight (17.5 <= BMI < 18.5: 53kg / 172cm = BMI 17.9) in fatLoss -> protects against unsafe deficit without falsely blocking maintenance/muscleGain
      final DailyNutritionTargets mildUnderFatLoss =
          calculator.calculateDailyTargets(
            healthy28.copyWith(
              weightKg: 53,
              heightCm: 172,
              fitnessGoal: FitnessGoal.fatLoss,
            ),
          );
      expect(mildUnderFatLoss.isConservativeMode, isFalse);
      expect(mildUnderFatLoss.hasLowBmiDeficitProtection, isTrue);
      expect(
        mildUnderFatLoss.targetEnergyKcal,
        greaterThanOrEqualTo(mildUnderFatLoss.tdeeKcal),
      );
    });

    test('9. missing nutrition fields remain null, never become 0, and trigger safe fallback', () {
      const Food missingMacroFood = Food(
        id: 'food_missing_test',
        nameZh: '缺失数据测试食材',
        nameEn: 'Missing Data Food',
        aliases: <String>[],
        primaryCategoryId: 'meat_poultry',
        portionGroup: PortionGroup.highProtein,
        nutritionTags: <String>['high_protein'],
        imagePath: 'assets/images/placeholder_food.webp',
        imageLicense: 'test',
        ediblePart: '可食部',
        defaultStateCode: 'raw',
        oneLineBenefit: '测试',
        keyVitamins: <String>[],
        keyMinerals: <String>[],
        featuredNutrients: <String>[],
        whyRecommended: '测试',
        bodyBenefits: '测试',
        fitnessValue: '测试',
        eatingSuggestions: '测试',
        precautions: '测试',
        allergens: <String>[],
        dataSource: 'test',
        dataVersion: 'v1',
        lastVerifiedDate: '2026-12-28',
        reviewStatus: ReviewStatus.approved,
        states: <FoodNutritionState>[
          FoodNutritionState(
            id: 'food_missing_test__raw',
            foodId: 'food_missing_test',
            stateCode: 'raw',
            stateLabel: '生重',
            weightBasisLabel: '生重',
            yieldFromBase: 1.0,
            energyKcal: 110,
            proteinG: null,
            fatG: null,
            carbsG: 0.0,
            fiberG: null,
            typicalServingMinG: 100,
            typicalServingMaxG: 160,
          ),
        ],
      );

      final NutritionPortionResult res = calculator.calculate(
        food: missingMacroFood,
        profile: const UserProfile(weightKg: 70, sex: BiologicalSex.male),
      );

      expect(res.isFallbackEstimate, isTrue);
      expect(res.limitations, isNotEmpty);
      expect(res.recommendedGrams, inInclusiveRange(100, 160));
      expect(res.estimatedNutrients.proteinG, isNull);
      expect(res.estimatedNutrients.fatG, isNull);
      expect(res.estimatedNutrients.fiberG, isNull);
      expect(res.estimatedNutrients.carbsG, 0.0);
      expect(
        NumberFormatters.formatNullableNumber(res.estimatedNutrients.proteinG),
        '暂无数据',
      );
    });

    test('10 & 11. all 100 foods pass calculation boundary, finiteness, compliance, and extreme-input safety checks', () {
      final List<UserProfile> testProfiles = <UserProfile>[
        const UserProfile(
          weightKg: 68,
          heightCm: 172,
          age: 28,
          sex: BiologicalSex.male,
          fitnessGoal: FitnessGoal.muscleGain,
          weeklyWorkouts: 4,
          activityLevel: ActivityLevel.moderate,
          mealsPerDay: 3,
        ),
        const UserProfile(
          weightKg: 68,
          heightCm: 172,
          age: 28,
          sex: BiologicalSex.male,
          fitnessGoal: FitnessGoal.fatLoss,
          weeklyWorkouts: 4,
          activityLevel: ActivityLevel.moderate,
          mealsPerDay: 3,
        ),
        const UserProfile(
          weightKg: 56,
          heightCm: 162,
          age: 32,
          sex: BiologicalSex.female,
          fitnessGoal: FitnessGoal.maintenance,
          weeklyWorkouts: 2,
          activityLevel: ActivityLevel.light,
          mealsPerDay: 4,
        ),
        const UserProfile(
          weightKg: 350,
          heightCm: 80,
          age: 14,
          sex: BiologicalSex.unspecified,
          fitnessGoal: FitnessGoal.fatLoss,
          weeklyWorkouts: 99,
          mealsPerDay: 0,
        ),
        const UserProfile(
          weightKg: -20,
          heightCm: 0,
          age: 92,
          sex: BiologicalSex.female,
          fitnessGoal: FitnessGoal.muscleGain,
          weeklyWorkouts: -5,
          mealsPerDay: 12,
        ),
        const UserProfile(
          weightKg: double.nan,
          heightCm: double.infinity,
          age: 30,
          sex: BiologicalSex.male,
          fitnessGoal: FitnessGoal.fatLoss,
        ),
      ];

      int foodsWithGoalDiff = 0;
      const UserProfile stdMale = UserProfile(
        weightKg: 68,
        heightCm: 172,
        age: 28,
        sex: BiologicalSex.male,
        weeklyWorkouts: 3,
        activityLevel: ActivityLevel.moderate,
        mealsPerDay: 3,
      );

      for (final Food food in all100Foods) {
        // Verify dynamic guidance differs between muscleGain and fatLoss for EVERY single one of the 100 foods!
        final NutritionPortionResult mRes = calculator.calculate(
          food: food,
          profile: stdMale.copyWith(fitnessGoal: FitnessGoal.muscleGain),
        );
        final NutritionPortionResult fRes = calculator.calculate(
          food: food,
          profile: stdMale.copyWith(fitnessGoal: FitnessGoal.fatLoss),
        );
        final NutritionPortionResult kRes = calculator.calculate(
          food: food,
          profile: stdMale.copyWith(fitnessGoal: FitnessGoal.maintenance),
        );

        expect(
          mRes.guidance.goalFitnessValue,
          isNot(fRes.guidance.goalFitnessValue),
          reason: '${food.id} goalFitnessValue must differ across goals',
        );
        expect(
          mRes.guidance.whyRecommended,
          isNot(fRes.guidance.whyRecommended),
          reason: '${food.id} whyRecommended must differ across goals',
        );
        if (mRes.recommendedGrams != fRes.recommendedGrams ||
            mRes.recommendedGrams != kRes.recommendedGrams) {
          foodsWithGoalDiff++;
        }

        // Verify every state × every test profile (including extreme/NaN/negative inputs)
        for (final FoodNutritionState st in food.states) {
          for (final UserProfile p in testProfiles) {
            final NutritionPortionResult res = calculator.calculate(
              food: food,
              profile: p,
              stateCode: st.stateCode,
            );

            expect(
              res.recommendedGrams.isFinite &&
                  res.recommendedGrams >= st.typicalServingMinG &&
                  res.recommendedGrams <= st.typicalServingMaxG,
              isTrue,
              reason:
                  '${food.id}/${st.stateCode} out of bounds: ${res.recommendedGrams}',
            );
            expect(
              res.minGrams.isFinite &&
                  res.minGrams >= st.typicalServingMinG &&
                  res.minGrams <= res.recommendedGrams,
              isTrue,
            );
            expect(
              res.maxGrams.isFinite &&
                  res.maxGrams >= res.recommendedGrams &&
                  res.maxGrams <= st.typicalServingMaxG,
              isTrue,
            );

            final DailyNutritionTargets dt = res.dailyTargets;
            expect(dt.bmrKcal.isFinite && dt.bmrKcal > 0, isTrue);
            expect(dt.tdeeKcal.isFinite && dt.tdeeKcal > 0, isTrue);
            expect(
              dt.targetEnergyKcal.isFinite && dt.targetEnergyKcal >= 1200.0,
              isTrue,
            );
            expect(dt.proteinGrams.isFinite && dt.proteinGrams > 0, isTrue);
            expect(dt.fatGrams.isFinite && dt.fatGrams > 0, isTrue);
            expect(dt.carbsGrams.isFinite && dt.carbsGrams > 0, isTrue);

            expect(res.guidance.oneLineSummary.trim(), isNotEmpty);
            expect(res.guidance.whyRecommended.trim(), isNotEmpty);
            expect(res.guidance.bodyBenefits.trim(), isNotEmpty);
            expect(res.guidance.goalFitnessValue.trim(), isNotEmpty);

            // Ensure ZERO prohibited pseudoscience claims in dynamically generated copy!
            final String generatedCopy = <String>[
              res.guidance.oneLineSummary,
              res.guidance.whyRecommended,
              res.guidance.bodyBenefits,
              res.guidance.goalFitnessValue,
            ].join(' ');
            for (final String banned in AppConstants.prohibitedHealthClaims) {
              expect(
                generatedCopy.contains(banned),
                isFalse,
                reason:
                    'Generated copy for ${food.id} contains prohibited claim "$banned"',
              );
            }
          }
        }
      }

      // Over 90% of the 100 foods legitimately vary portion across goals (the small remainder hit safe upper bounds like liver/lemon)
      expect(foodsWithGoalDiff, greaterThanOrEqualTo(90));
    });
  });
}
