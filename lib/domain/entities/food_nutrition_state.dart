import 'nutrition_portion_result.dart';

class FoodNutritionState {
  const FoodNutritionState({
    required this.id,
    required this.foodId,
    required this.stateCode,
    required this.stateLabel,
    required this.weightBasisLabel,
    required this.yieldFromBase,
    required this.typicalServingMinG,
    required this.typicalServingMaxG,
    this.energyKcal,
    this.proteinG,
    this.fatG,
    this.carbsG,
    this.fiberG,
    this.referenceNote,
  });

  final String id;
  final String foodId;
  final String stateCode;
  final String stateLabel;
  final String weightBasisLabel;
  final double yieldFromBase;

  /// Per 100g nutrition values. Null explicitly represents unknown data, never 0.
  final double? energyKcal;
  final double? proteinG;
  final double? fatG;
  final double? carbsG;
  final double? fiberG;

  final double typicalServingMinG;
  final double typicalServingMaxG;
  final String? referenceNote;

  bool get hasMissingAnyMacro =>
      energyKcal == null ||
      proteinG == null ||
      fatG == null ||
      carbsG == null ||
      fiberG == null;

  NutritionAmount scaledForGrams(double grams) {
    final double safeGrams =
        (!grams.isFinite || grams <= 0) ? 0.0 : grams;
    final double factor = safeGrams / 100.0;
    return NutritionAmount(
      grams: safeGrams,
      energyKcal: energyKcal == null ? null : energyKcal! * factor,
      proteinG: proteinG == null ? null : proteinG! * factor,
      fatG: fatG == null ? null : fatG! * factor,
      carbsG: carbsG == null ? null : carbsG! * factor,
      fiberG: fiberG == null ? null : fiberG! * factor,
    );
  }

  factory FoodNutritionState.fromDbMap(Map<String, Object?> map) {
    return FoodNutritionState(
      id: map['id']! as String,
      foodId: map['food_id']! as String,
      stateCode: map['state_code']! as String,
      stateLabel: map['state_label']! as String,
      weightBasisLabel: map['weight_basis_label']! as String,
      yieldFromBase: (map['yield_from_base']! as num).toDouble(),
      energyKcal: (map['energy_kcal'] as num?)?.toDouble(),
      proteinG: (map['protein_g'] as num?)?.toDouble(),
      fatG: (map['fat_g'] as num?)?.toDouble(),
      carbsG: (map['carbs_g'] as num?)?.toDouble(),
      fiberG: (map['fiber_g'] as num?)?.toDouble(),
      typicalServingMinG: (map['typical_serving_min_g']! as num).toDouble(),
      typicalServingMaxG: (map['typical_serving_max_g']! as num).toDouble(),
      referenceNote: map['reference_note'] as String?,
    );
  }

  factory FoodNutritionState.fromJson(
    String foodId,
    Map<String, dynamic> json,
  ) {
    final String stateCode = json['stateCode'] as String;
    return FoodNutritionState(
      id: json['id'] as String? ?? '${foodId}__$stateCode',
      foodId: foodId,
      stateCode: stateCode,
      stateLabel: json['stateLabel'] as String,
      weightBasisLabel: json['weightBasisLabel'] as String,
      yieldFromBase: (json['yieldFromBase'] as num? ?? 1.0).toDouble(),
      energyKcal: (json['energyKcal'] as num?)?.toDouble(),
      proteinG: (json['proteinG'] as num?)?.toDouble(),
      fatG: (json['fatG'] as num?)?.toDouble(),
      carbsG: (json['carbsG'] as num?)?.toDouble(),
      fiberG: (json['fiberG'] as num?)?.toDouble(),
      typicalServingMinG: (json['typicalServingMinG'] as num).toDouble(),
      typicalServingMaxG: (json['typicalServingMaxG'] as num).toDouble(),
      referenceNote: json['referenceNote'] as String?,
    );
  }

  Map<String, Object?> toDbMap() {
    return <String, Object?>{
      'id': id,
      'food_id': foodId,
      'state_code': stateCode,
      'state_label': stateLabel,
      'weight_basis_label': weightBasisLabel,
      'yield_from_base': yieldFromBase,
      'energy_kcal': energyKcal,
      'protein_g': proteinG,
      'fat_g': fatG,
      'carbs_g': carbsG,
      'fiber_g': fiberG,
      'typical_serving_min_g': typicalServingMinG,
      'typical_serving_max_g': typicalServingMaxG,
      'reference_note': referenceNote,
    };
  }
}
