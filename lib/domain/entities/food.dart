import 'dart:convert';

import '../../core/constants/app_constants.dart';
import 'food_nutrition_state.dart';

enum ReviewStatus {
  approved('approved'),
  draft('draft'),
  rejected('rejected');

  const ReviewStatus(this.code);
  final String code;

  static ReviewStatus fromCode(String code) {
    return ReviewStatus.values.firstWhere(
      (ReviewStatus s) => s.code == code,
      orElse: () => ReviewStatus.draft,
    );
  }
}

enum PortionGroup {
  highProtein('high_protein'),
  staple('staple'),
  vegetable('vegetable'),
  fruit('fruit'),
  nutSeed('nut_seed'),
  dairy('dairy'),
  legume('legume'),
  other('other');

  const PortionGroup(this.code);
  final String code;

  static PortionGroup fromCode(String code) {
    return PortionGroup.values.firstWhere(
      (PortionGroup g) => g.code == code,
      orElse: () => PortionGroup.other,
    );
  }
}

class Food {
  const Food({
    required this.id,
    required this.nameZh,
    required this.nameEn,
    required this.aliases,
    required this.primaryCategoryId,
    required this.portionGroup,
    required this.nutritionTags,
    required this.imagePath,
    required this.imageLicense,
    required this.ediblePart,
    required this.defaultStateCode,
    required this.oneLineBenefit,
    required this.keyVitamins,
    required this.keyMinerals,
    required this.featuredNutrients,
    required this.whyRecommended,
    required this.bodyBenefits,
    required this.fitnessValue,
    required this.eatingSuggestions,
    required this.precautions,
    required this.allergens,
    required this.dataSource,
    required this.dataVersion,
    required this.lastVerifiedDate,
    required this.reviewStatus,
    required this.states,
  });

  final String id;
  final String nameZh;
  final String nameEn;
  final List<String> aliases;
  final String primaryCategoryId;
  final PortionGroup portionGroup;
  final List<String> nutritionTags;
  final String imagePath;
  final String imageLicense;
  final String ediblePart;
  final String defaultStateCode;
  final String oneLineBenefit;
  final List<String> keyVitamins;
  final List<String> keyMinerals;
  final List<String> featuredNutrients;
  final String whyRecommended;
  final String bodyBenefits;
  final String fitnessValue;
  final String eatingSuggestions;
  final String precautions;
  final List<String> allergens;
  final String dataSource;
  final String dataVersion;
  final String lastVerifiedDate;
  final ReviewStatus reviewStatus;
  final List<FoodNutritionState> states;

  bool get isApproved => reviewStatus == ReviewStatus.approved;

  /// Canonical offline asset path for this food's image (alias of [imagePath]).
  String get imageAsset => imagePath;

  bool get hasDedicatedPhoto =>
      imagePath.isNotEmpty && imagePath != AppConstants.placeholderImagePath;

  FoodNutritionState get defaultState => stateByCode(defaultStateCode);

  FoodNutritionState stateByCode(String code) {
    for (final FoodNutritionState state in states) {
      if (state.stateCode == code) return state;
    }
    return states.first;
  }

  bool matchesQuery(String rawQuery) {
    final String query = rawQuery.trim().toLowerCase();
    if (query.isEmpty) return true;
    if (nameZh.toLowerCase().contains(query)) return true;
    if (nameEn.toLowerCase().contains(query)) return true;
    for (final String alias in aliases) {
      if (alias.toLowerCase().contains(query)) return true;
    }
    return false;
  }

  bool hasAnyAllergen(Iterable<String> userAllergens) {
    if (allergens.isEmpty) return false;
    final Set<String> allergenSet = allergens.toSet();
    for (final String item in userAllergens) {
      if (allergenSet.contains(item)) return true;
    }
    return false;
  }

  factory Food.fromDbMap(
    Map<String, Object?> map,
    List<FoodNutritionState> states,
  ) {
    return Food(
      id: map['id']! as String,
      nameZh: map['name_zh']! as String,
      nameEn: map['name_en']! as String,
      aliases: _decodeStringList(map['aliases_json']! as String),
      primaryCategoryId: map['primary_category_id']! as String,
      portionGroup: PortionGroup.fromCode(map['portion_group']! as String),
      nutritionTags: _decodeStringList(map['nutrition_tags_json']! as String),
      imagePath: map['image_path']! as String,
      imageLicense: map['image_license']! as String,
      ediblePart: map['edible_part']! as String,
      defaultStateCode: map['default_state_code']! as String,
      oneLineBenefit: map['one_line_benefit']! as String,
      keyVitamins: _decodeStringList(map['key_vitamins_json']! as String),
      keyMinerals: _decodeStringList(map['key_minerals_json']! as String),
      featuredNutrients: _decodeStringList(
        map['featured_nutrients_json']! as String,
      ),
      whyRecommended: map['why_recommended']! as String,
      bodyBenefits: map['body_benefits']! as String,
      fitnessValue: map['fitness_value']! as String,
      eatingSuggestions: map['eating_suggestions']! as String,
      precautions: map['precautions']! as String,
      allergens: _decodeStringList(map['allergens_json']! as String),
      dataSource: map['data_source']! as String,
      dataVersion: map['data_version']! as String,
      lastVerifiedDate: map['last_verified_date']! as String,
      reviewStatus: ReviewStatus.fromCode(map['review_status']! as String),
      states: List<FoodNutritionState>.unmodifiable(states),
    );
  }

  factory Food.fromJson(Map<String, dynamic> json) {
    final String id = json['id'] as String;
    final List<dynamic> rawStates = json['states'] as List<dynamic>;
    final List<FoodNutritionState> parsedStates = rawStates
        .map(
          (dynamic item) => FoodNutritionState.fromJson(
            id,
            item as Map<String, dynamic>,
          ),
        )
        .toList(growable: false);

    return Food(
      id: id,
      nameZh: json['nameZh'] as String,
      nameEn: json['nameEn'] as String,
      aliases: List<String>.unmodifiable(
        (json['aliases'] as List<dynamic>).cast<String>(),
      ),
      primaryCategoryId: json['primaryCategoryId'] as String,
      portionGroup: PortionGroup.fromCode(json['portionGroup'] as String),
      nutritionTags: List<String>.unmodifiable(
        (json['nutritionTags'] as List<dynamic>).cast<String>(),
      ),
      imagePath:
          json['imageAsset'] as String? ??
          json['imagePath'] as String? ??
          AppConstants.placeholderImagePath,
      imageLicense: json['imageLicense'] as String,
      ediblePart: json['ediblePart'] as String,
      defaultStateCode: json['defaultStateCode'] as String,
      oneLineBenefit: json['oneLineBenefit'] as String,
      keyVitamins: List<String>.unmodifiable(
        (json['keyVitamins'] as List<dynamic>).cast<String>(),
      ),
      keyMinerals: List<String>.unmodifiable(
        (json['keyMinerals'] as List<dynamic>).cast<String>(),
      ),
      featuredNutrients: List<String>.unmodifiable(
        (json['featuredNutrients'] as List<dynamic>).cast<String>(),
      ),
      whyRecommended: json['whyRecommended'] as String,
      bodyBenefits: json['bodyBenefits'] as String,
      fitnessValue: json['fitnessValue'] as String,
      eatingSuggestions: json['eatingSuggestions'] as String,
      precautions: json['precautions'] as String,
      allergens: List<String>.unmodifiable(
        (json['allergens'] as List<dynamic>).cast<String>(),
      ),
      dataSource: json['dataSource'] as String,
      dataVersion: json['dataVersion'] as String,
      lastVerifiedDate: json['lastVerifiedDate'] as String,
      reviewStatus: ReviewStatus.fromCode(json['reviewStatus'] as String),
      states: List<FoodNutritionState>.unmodifiable(parsedStates),
    );
  }

  Map<String, Object?> toDbMap() {
    return <String, Object?>{
      'id': id,
      'name_zh': nameZh,
      'name_en': nameEn,
      'aliases_json': jsonEncode(aliases),
      'primary_category_id': primaryCategoryId,
      'portion_group': portionGroup.code,
      'nutrition_tags_json': jsonEncode(nutritionTags),
      'image_path': imagePath,
      'image_license': imageLicense,
      'edible_part': ediblePart,
      'default_state_code': defaultStateCode,
      'one_line_benefit': oneLineBenefit,
      'key_vitamins_json': jsonEncode(keyVitamins),
      'key_minerals_json': jsonEncode(keyMinerals),
      'featured_nutrients_json': jsonEncode(featuredNutrients),
      'why_recommended': whyRecommended,
      'body_benefits': bodyBenefits,
      'fitness_value': fitnessValue,
      'eating_suggestions': eatingSuggestions,
      'precautions': precautions,
      'allergens_json': jsonEncode(allergens),
      'data_source': dataSource,
      'data_version': dataVersion,
      'last_verified_date': lastVerifiedDate,
      'review_status': reviewStatus.code,
    };
  }

  static List<String> _decodeStringList(String raw) {
    final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
    return List<String>.unmodifiable(decoded.cast<String>());
  }
}
