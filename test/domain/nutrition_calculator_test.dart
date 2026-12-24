import 'package:flutter_test/flutter_test.dart';
import 'package:what_to_eat_today/core/utils/number_formatters.dart';
import 'package:what_to_eat_today/domain/entities/food.dart';
import 'package:what_to_eat_today/domain/entities/food_nutrition_state.dart';
import 'package:what_to_eat_today/domain/entities/nutrition_portion_result.dart';
import 'package:what_to_eat_today/domain/entities/user_profile.dart';
import 'package:what_to_eat_today/domain/services/nutrition_calculator.dart';

Food _chickenFood() {
  return const Food(
    id: 'food_chicken_breast',
    nameZh: '鸡胸肉',
    nameEn: 'Chicken Breast',
    aliases: <String>['鸡脯肉'],
    primaryCategoryId: 'meat_poultry',
    portionGroup: PortionGroup.highProtein,
    nutritionTags: <String>['high_protein', 'low_fat'],
    imagePath: 'assets/images/placeholder_food.webp',
    imageLicense: 'test',
    ediblePart: '去皮去骨鸡胸肉',
    defaultStateCode: 'raw',
    oneLineBenefit: '高蛋白低脂',
    keyVitamins: <String>['烟酸'],
    keyMinerals: <String>['硒'],
    featuredNutrients: <String>['完全蛋白'],
    whyRecommended: '优质蛋白',
    bodyBenefits: '支持组织修复',
    fitnessValue: '支持肌肉恢复',
    eatingSuggestions: '清蒸',
    precautions: '彻底烹熟',
    allergens: <String>[],
    dataSource: 'USDA',
    dataVersion: 'v1.0.0',
    lastVerifiedDate: '2026-12-24',
    reviewStatus: ReviewStatus.approved,
    states: <FoodNutritionState>[
      FoodNutritionState(
        id: 'food_chicken_breast__raw',
        foodId: 'food_chicken_breast',
        stateCode: 'raw',
        stateLabel: '生重',
        weightBasisLabel: '生重',
        yieldFromBase: 1.0,
        energyKcal: 120,
        proteinG: 22.5,
        fatG: 2.6,
        carbsG: 0.0,
        fiberG: 0.0,
        typicalServingMinG: 100,
        typicalServingMaxG: 200,
      ),
      FoodNutritionState(
        id: 'food_chicken_breast__cooked',
        foodId: 'food_chicken_breast',
        stateCode: 'cooked',
        stateLabel: '熟重',
        weightBasisLabel: '熟重',
        yieldFromBase: 0.75,
        energyKcal: 165,
        proteinG: 31.0,
        fatG: 3.6,
        carbsG: 0.0,
        fiberG: 0.0,
        typicalServingMinG: 75,
        typicalServingMaxG: 155,
      ),
    ],
  );
}

Food _oatsFood() {
  return const Food(
    id: 'food_oats',
    nameZh: '燕麦片',
    nameEn: 'Oats',
    aliases: <String>['纯燕麦'],
    primaryCategoryId: 'grain_tuber',
    portionGroup: PortionGroup.staple,
    nutritionTags: <String>['complex_carb', 'high_fiber'],
    imagePath: 'assets/images/placeholder_food.webp',
    imageLicense: 'test',
    ediblePart: '纯燕麦片',
    defaultStateCode: 'dry',
    oneLineBenefit: '全谷物主食',
    keyVitamins: <String>['维生素B1'],
    keyMinerals: <String>['镁'],
    featuredNutrients: <String>['β-葡聚糖'],
    whyRecommended: '慢碳水',
    bodyBenefits: '支持肠道健康',
    fitnessValue: '训练供能',
    eatingSuggestions: '水煮',
    precautions: '麸质交叉接触',
    allergens: <String>['gluten'],
    dataSource: 'USDA',
    dataVersion: 'v1.0.0',
    lastVerifiedDate: '2026-12-24',
    reviewStatus: ReviewStatus.approved,
    states: <FoodNutritionState>[
      FoodNutritionState(
        id: 'food_oats__dry',
        foodId: 'food_oats',
        stateCode: 'dry',
        stateLabel: '干重',
        weightBasisLabel: '干重',
        yieldFromBase: 1.0,
        energyKcal: 379,
        proteinG: 13.2,
        fatG: 6.5,
        carbsG: 67.7,
        fiberG: 10.1,
        typicalServingMinG: 35,
        typicalServingMaxG: 85,
      ),
      FoodNutritionState(
        id: 'food_oats__cooked',
        foodId: 'food_oats',
        stateCode: 'cooked',
        stateLabel: '熟重',
        weightBasisLabel: '熟重',
        yieldFromBase: 4.0,
        energyKcal: 71,
        proteinG: 2.5,
        fatG: 1.5,
        carbsG: 12.0,
        fiberG: 1.7,
        typicalServingMinG: 150,
        typicalServingMaxG: 340,
      ),
    ],
  );
}

Food _walnutFood() {
  return const Food(
    id: 'food_walnut',
    nameZh: '核桃仁',
    nameEn: 'Walnuts',
    aliases: <String>['核桃'],
    primaryCategoryId: 'nut_seed',
    portionGroup: PortionGroup.nutSeed,
    nutritionTags: <String>['omega_3', 'healthy_fat'],
    imagePath: 'assets/images/placeholder_food.webp',
    imageLicense: 'test',
    ediblePart: '去壳核桃仁',
    defaultStateCode: 'dry',
    oneLineBenefit: '优质脂肪',
    keyVitamins: <String>['维生素E'],
    keyMinerals: <String>['镁'],
    featuredNutrients: <String>['ALA'],
    whyRecommended: 'Omega-3',
    bodyBenefits: '支持心血管',
    fitnessValue: '补充必需脂肪酸',
    eatingSuggestions: '原味食用',
    precautions: '控制份量',
    allergens: <String>['tree_nut'],
    dataSource: 'USDA',
    dataVersion: 'v1.0.0',
    lastVerifiedDate: '2026-12-24',
    reviewStatus: ReviewStatus.approved,
    states: <FoodNutritionState>[
      FoodNutritionState(
        id: 'food_walnut__dry',
        foodId: 'food_walnut',
        stateCode: 'dry',
        stateLabel: '干重',
        weightBasisLabel: '干重',
        yieldFromBase: 1.0,
        energyKcal: 654,
        proteinG: 15.2,
        fatG: 65.2,
        carbsG: 13.7,
        fiberG: 6.7,
        typicalServingMinG: 10,
        typicalServingMaxG: 30,
      ),
    ],
  );
}

Food _broccoliFood() {
  return const Food(
    id: 'food_broccoli',
    nameZh: '西兰花',
    nameEn: 'Broccoli',
    aliases: <String>[],
    primaryCategoryId: 'vegetable',
    portionGroup: PortionGroup.vegetable,
    nutritionTags: <String>['high_fiber', 'low_energy_density'],
    imagePath: 'assets/images/placeholder_food.webp',
    imageLicense: 'test',
    ediblePart: '花球',
    defaultStateCode: 'raw',
    oneLineBenefit: '深绿蔬菜',
    keyVitamins: <String>['维生素C'],
    keyMinerals: <String>['钾'],
    featuredNutrients: <String>['硫代葡萄糖苷'],
    whyRecommended: '低热量高纤维',
    bodyBenefits: '肠道健康',
    fitnessValue: '饱腹感',
    eatingSuggestions: '焯水',
    precautions: '适量',
    allergens: <String>[],
    dataSource: 'USDA',
    dataVersion: 'v1.0.0',
    lastVerifiedDate: '2026-12-24',
    reviewStatus: ReviewStatus.approved,
    states: <FoodNutritionState>[
      FoodNutritionState(
        id: 'food_broccoli__raw',
        foodId: 'food_broccoli',
        stateCode: 'raw',
        stateLabel: '生重',
        weightBasisLabel: '生重',
        yieldFromBase: 1.0,
        energyKcal: 34,
        proteinG: 2.8,
        fatG: 0.4,
        carbsG: 6.6,
        fiberG: 2.6,
        typicalServingMinG: 100,
        typicalServingMaxG: 250,
      ),
    ],
  );
}

void main() {
  const NutritionCalculator calculator = NutritionCalculator();

  group('NutritionCalculator', () {
    test('scales high-protein portions appropriately across body weights', () {
      final Food chicken = _chickenFood();

      final NutritionPortionResult lightUser = calculator.calculate(
        food: chicken,
        profile: const UserProfile(
          weightKg: 52,
          fitnessGoal: FitnessGoal.muscleGain,
          weeklyWorkouts: 4,
          mealsPerDay: 3,
        ),
      );
      final NutritionPortionResult heavyUser = calculator.calculate(
        food: chicken,
        profile: const UserProfile(
          weightKg: 88,
          fitnessGoal: FitnessGoal.muscleGain,
          weeklyWorkouts: 4,
          mealsPerDay: 3,
        ),
      );

      expect(heavyUser.recommendedGrams, greaterThan(lightUser.recommendedGrams));
      expect(lightUser.weightBasisLabel, '生重');
      expect(lightUser.singleServingSummary, contains('生重'));
      expect(lightUser.explanationSteps, isNotEmpty);
    });

    test('adjusts staple, nut, and vegetable portions by fitness goal', () {
      final Food oats = _oatsFood();
      final Food walnut = _walnutFood();
      final Food broccoli = _broccoliFood();

      const UserProfile muscleProfile = UserProfile(
        weightKg: 75,
        heightCm: 178,
        age: 26,
        fitnessGoal: FitnessGoal.muscleGain,
        weeklyWorkouts: 4,
      );
      const UserProfile fatLossProfile = UserProfile(
        weightKg: 75,
        heightCm: 178,
        age: 26,
        fitnessGoal: FitnessGoal.fatLoss,
        weeklyWorkouts: 4,
      );

      final NutritionPortionResult oatsMuscle = calculator.calculate(
        food: oats,
        profile: muscleProfile,
      );
      final NutritionPortionResult oatsFatLoss = calculator.calculate(
        food: oats,
        profile: fatLossProfile,
      );
      expect(oatsMuscle.recommendedGrams, greaterThan(oatsFatLoss.recommendedGrams));

      final NutritionPortionResult walnutMuscle = calculator.calculate(
        food: walnut,
        profile: muscleProfile,
      );
      final NutritionPortionResult walnutFatLoss = calculator.calculate(
        food: walnut,
        profile: fatLossProfile,
      );
      expect(walnutMuscle.recommendedGrams, greaterThan(walnutFatLoss.recommendedGrams));
      expect(walnutFatLoss.recommendedGrams, inInclusiveRange(10, 15));

      final NutritionPortionResult vegMuscle = calculator.calculate(
        food: broccoli,
        profile: muscleProfile,
      );
      final NutritionPortionResult vegFatLoss = calculator.calculate(
        food: broccoli,
        profile: fatLossProfile,
      );
      expect(vegFatLoss.recommendedGrams, greaterThan(vegMuscle.recommendedGrams));
    });

    test('converts raw/cooked and dry/cooked weights accurately and scales nutrients', () {
      final Food chicken = _chickenFood();
      final FoodNutritionState raw = chicken.stateByCode('raw');
      final FoodNutritionState cooked = chicken.stateByCode('cooked');

      final double rawToCooked = calculator.convertWeight(
        160,
        from: raw,
        to: cooked,
      );
      expect(rawToCooked, closeTo(120.0, 0.01));

      final double cookedToRaw = calculator.convertWeight(
        120,
        from: cooked,
        to: raw,
      );
      expect(cookedToRaw, closeTo(160.0, 0.01));

      final NutritionPortionResult res = calculator.calculate(
        food: chicken,
        profile: const UserProfile(weightKg: 70),
        stateCode: 'cooked',
      );
      expect(res.weightBasisLabel, '熟重');
      expect(
        res.estimatedNutrients.proteinG,
        closeTo(res.recommendedGrams * 31.0 / 100.0, 0.01),
      );
    });

    test('preserves null for missing nutrition fields and never writes 0', () {
      final Food missingMacroFood = Food(
        id: 'food_missing_test',
        nameZh: '缺失数据测试食材',
        nameEn: 'Missing Data Food',
        aliases: const <String>[],
        primaryCategoryId: 'meat_poultry',
        portionGroup: PortionGroup.highProtein,
        nutritionTags: const <String>['high_protein'],
        imagePath: 'assets/images/placeholder_food.webp',
        imageLicense: 'test',
        ediblePart: '可食部',
        defaultStateCode: 'raw',
        oneLineBenefit: '测试',
        keyVitamins: const <String>[],
        keyMinerals: const <String>[],
        featuredNutrients: const <String>[],
        whyRecommended: '测试',
        bodyBenefits: '测试',
        fitnessValue: '测试',
        eatingSuggestions: '测试',
        precautions: '测试',
        allergens: const <String>[],
        dataSource: 'test',
        dataVersion: 'v1',
        lastVerifiedDate: '2026-12-24',
        reviewStatus: ReviewStatus.approved,
        states: const <FoodNutritionState>[
          FoodNutritionState(
            id: 'food_missing_test__raw',
            foodId: 'food_missing_test',
            stateCode: 'raw',
            stateLabel: '生重',
            weightBasisLabel: '生重',
            yieldFromBase: 1.0,
            energyKcal: 110,
            proteinG: null, // Unknown value MUST remain null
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
        profile: const UserProfile(weightKg: 70),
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

    test('clamps extreme user inputs safely and protects special populations', () {
      final Food chicken = _chickenFood();

      final NutritionPortionResult extremeRes = calculator.calculate(
        food: chicken,
        profile: const UserProfile(
          weightKg: 350,
          heightCm: 80,
          age: 25,
          mealsPerDay: 1,
          weeklyWorkouts: 99,
        ),
      );
      expect(extremeRes.recommendedGrams, inInclusiveRange(100, 200));
      expect(extremeRes.limitations, isNotEmpty);

      final NutritionPortionResult specialRes = calculator.calculate(
        food: chicken,
        profile: const UserProfile(
          weightKg: 90,
          age: 16,
          fitnessGoal: FitnessGoal.muscleGain,
          isSpecialPopulation: true,
        ),
      );
      expect(specialRes.isFallbackEstimate, isTrue);
      expect(
        specialRes.limitations.any((String s) => s.contains('特殊人群')),
        isTrue,
      );
    });
  });
}
