import 'food.dart';

enum CategoryKind {
  primary('primary'),
  tagFilter('tag_filter');

  const CategoryKind(this.code);
  final String code;

  static CategoryKind fromCode(String code) {
    return CategoryKind.values.firstWhere(
      (CategoryKind item) => item.code == code,
      orElse: () => CategoryKind.primary,
    );
  }
}

class FoodCategory {
  const FoodCategory({
    required this.id,
    required this.name,
    required this.shortName,
    required this.kind,
    required this.sortOrder,
    this.tagKey,
    this.showInRandomBar = true,
    this.showInLibraryBar = true,
  });

  final String id;
  final String name;
  final String shortName;
  final CategoryKind kind;
  final String? tagKey;
  final int sortOrder;
  final bool showInRandomBar;
  final bool showInLibraryBar;

  bool matchesFood(Food food) {
    if (kind == CategoryKind.primary) {
      return food.primaryCategoryId == id;
    }
    if (tagKey == null || tagKey!.isEmpty) {
      return false;
    }
    return food.nutritionTags.contains(tagKey);
  }

  factory FoodCategory.fromMap(Map<String, Object?> map) {
    return FoodCategory(
      id: map['id']! as String,
      name: map['name']! as String,
      shortName: map['short_name']! as String,
      kind: CategoryKind.fromCode(map['kind']! as String),
      tagKey: map['tag_key'] as String?,
      sortOrder: (map['sort_order']! as num).toInt(),
      showInRandomBar: ((map['show_in_random_bar'] ?? 1) as num).toInt() == 1,
      showInLibraryBar: ((map['show_in_library_bar'] ?? 1) as num).toInt() == 1,
    );
  }

  factory FoodCategory.fromJson(Map<String, dynamic> json) {
    return FoodCategory(
      id: json['id'] as String,
      name: json['name'] as String,
      shortName: json['shortName'] as String,
      kind: CategoryKind.fromCode(json['kind'] as String),
      tagKey: json['tagKey'] as String?,
      sortOrder: (json['sortOrder'] as num).toInt(),
      showInRandomBar: json['showInRandomBar'] as bool? ?? true,
      showInLibraryBar: json['showInLibraryBar'] as bool? ?? true,
    );
  }

  Map<String, Object?> toDbMap() {
    return <String, Object?>{
      'id': id,
      'name': name,
      'short_name': shortName,
      'kind': kind.code,
      'tag_key': tagKey,
      'sort_order': sortOrder,
      'show_in_random_bar': showInRandomBar ? 1 : 0,
      'show_in_library_bar': showInLibraryBar ? 1 : 0,
    };
  }
}
