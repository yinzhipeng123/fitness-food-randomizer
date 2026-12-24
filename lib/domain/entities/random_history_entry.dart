class RandomHistoryEntry {
  const RandomHistoryEntry({
    required this.foodId,
    required this.drawnAt,
    this.id,
    this.categoryFilterId,
  });

  final int? id;
  final String foodId;
  final String? categoryFilterId;
  final DateTime drawnAt;

  factory RandomHistoryEntry.fromDbMap(Map<String, Object?> map) {
    return RandomHistoryEntry(
      id: (map['id'] as num?)?.toInt(),
      foodId: map['food_id']! as String,
      categoryFilterId: map['category_filter_id'] as String?,
      drawnAt: DateTime.fromMillisecondsSinceEpoch(
        (map['drawn_at']! as num).toInt(),
        isUtc: true,
      ),
    );
  }

  Map<String, Object?> toDbMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'food_id': foodId,
      'category_filter_id': categoryFilterId,
      'drawn_at': drawnAt.toUtc().millisecondsSinceEpoch,
    };
  }
}
