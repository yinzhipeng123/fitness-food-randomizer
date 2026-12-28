import 'daily_nutrition_targets.dart';
import 'food_nutrition_state.dart';
import 'user_profile.dart';

class NutritionAmount {
  const NutritionAmount({
    required this.grams,
    this.energyKcal,
    this.proteinG,
    this.fatG,
    this.carbsG,
    this.fiberG,
  });

  final double grams;
  final double? energyKcal;
  final double? proteinG;
  final double? fatG;
  final double? carbsG;
  final double? fiberG;
}

/// Goal-driven, food-data-grounded personalized nutrition copy generated for a
/// specific food, active state, and user profile.
class PersonalizedFoodGuidance {
  const PersonalizedFoodGuidance({
    required this.oneLineSummary,
    required this.whyRecommended,
    required this.bodyBenefits,
    required this.goalFitnessValue,
  });

  final String oneLineSummary;
  final String whyRecommended;
  final String bodyBenefits;
  final String goalFitnessValue;
}

class NutritionPortionResult {
  const NutritionPortionResult({
    required this.foodId,
    required this.state,
    required this.recommendedGrams,
    required this.minGrams,
    required this.maxGrams,
    required this.weightBasisLabel,
    required this.singleServingSummary,
    required this.dailyReferenceGuidance,
    required this.explanationSteps,
    required this.limitations,
    required this.disclaimer,
    required this.isFallbackEstimate,
    required this.estimatedNutrients,
    required this.dailyTargets,
    required this.guidance,
    required this.conservativeReasons,
  });

  final String foodId;
  final FoodNutritionState state;
  final double recommendedGrams;
  final double minGrams;
  final double maxGrams;
  final String weightBasisLabel;
  final String singleServingSummary;
  final String dailyReferenceGuidance;
  final List<String> explanationSteps;
  final List<String> limitations;
  final String disclaimer;
  final bool isFallbackEstimate;
  final NutritionAmount estimatedNutrients;
  final DailyNutritionTargets dailyTargets;
  final PersonalizedFoodGuidance guidance;
  final List<ConservativeModeReason> conservativeReasons;
}
