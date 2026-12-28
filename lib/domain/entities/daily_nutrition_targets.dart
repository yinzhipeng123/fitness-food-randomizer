import 'user_profile.dart';

/// Complete daily nutrition reference targets derived from user body metrics,
/// sex, training frequency, daily activity level, meal count, and fitness goal.
class DailyNutritionTargets {
  const DailyNutritionTargets({
    required this.bmrKcal,
    required this.tdeeKcal,
    required this.workoutBonusKcal,
    required this.targetEnergyKcal,
    required this.energyMinKcal,
    required this.energyMaxKcal,
    required this.proteinGrams,
    required this.proteinMinGrams,
    required this.proteinMaxGrams,
    required this.fatGrams,
    required this.fatMinGrams,
    required this.fatMaxGrams,
    required this.carbsGrams,
    required this.carbsMinGrams,
    required this.carbsMaxGrams,
    required this.bmi,
    required this.macroReferenceWeightKg,
    required this.usedAdjustedBodyWeight,
    required this.goal,
    required this.sex,
    required this.mealsPerDay,
    required this.weeklyWorkouts,
    required this.conservativeReasons,
    required this.missingProfileFields,
    required this.hasLowBmiDeficitProtection,
    required this.strategySummary,
    required this.safetyNotices,
    required this.formulaReference,
  });

  final double bmrKcal;
  final double tdeeKcal;
  final double workoutBonusKcal;
  final double targetEnergyKcal;
  final double energyMinKcal;
  final double energyMaxKcal;

  final double proteinGrams;
  final double proteinMinGrams;
  final double proteinMaxGrams;

  final double fatGrams;
  final double fatMinGrams;
  final double fatMaxGrams;

  final double carbsGrams;
  final double carbsMinGrams;
  final double carbsMaxGrams;

  final double bmi;
  final double macroReferenceWeightKg;
  final bool usedAdjustedBodyWeight;

  final FitnessGoal goal;
  final BiologicalSex sex;
  final int mealsPerDay;
  final int weeklyWorkouts;

  final List<ConservativeModeReason> conservativeReasons;
  final List<String> missingProfileFields;
  final bool hasLowBmiDeficitProtection;

  final String strategySummary;
  final List<String> safetyNotices;
  final String formulaReference;

  bool get isConservativeMode => conservativeReasons.isNotEmpty;
  bool get usesNeutralSexEstimate => sex == BiologicalSex.unspecified;

  double get energyAdjustmentKcal => targetEnergyKcal - tdeeKcal;
  double get mealEnergyBudgetKcal => targetEnergyKcal / mealsPerDay;
  double get mealProteinBudgetG => proteinGrams / mealsPerDay;
  double get mealFatBudgetG => fatGrams / mealsPerDay;
  double get mealCarbBudgetG => carbsGrams / mealsPerDay;
}
