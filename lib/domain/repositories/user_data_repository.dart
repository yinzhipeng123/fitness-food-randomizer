import '../entities/random_history_entry.dart';

abstract class UserDataRepository {
  Future<Set<String>> getFavoriteFoodIds();

  Future<void> addFavorite(String foodId);

  Future<void> removeFavorite(String foodId);

  Future<List<RandomHistoryEntry>> getRecentHistory({int limit = 20});

  Future<void> recordRandomDraw({
    required String foodId,
    String? categoryFilterId,
  });

  Future<void> clearAllUserData();
}
