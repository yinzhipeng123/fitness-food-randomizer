import 'food_nutrition_state.dart';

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
}
