import 'package:flutter/material.dart';

import '../../domain/entities/category.dart';
import '../../domain/entities/daily_nutrition_targets.dart';
import '../../domain/entities/food.dart';
import '../../domain/entities/nutrition_portion_result.dart';
import '../../domain/entities/random_history_entry.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/food_repository.dart';
import '../../domain/repositories/user_data_repository.dart';
import '../../domain/repositories/user_preferences_repository.dart';
import '../../domain/services/food_randomizer.dart';
import '../../domain/services/nutrition_calculator.dart';

class AppController extends ChangeNotifier {
  AppController({
    required this._foodRepository,
    required this._userDataRepository,
    required this._preferencesRepository,
    required this._nutritionCalculator,
    required this._foodRandomizer,
  });

  final FoodRepository _foodRepository;
  final UserDataRepository _userDataRepository;
  final UserPreferencesRepository _preferencesRepository;
  final NutritionCalculator _nutritionCalculator;
  final FoodRandomizer _foodRandomizer;

  bool _isInitialized = false;
  List<FoodCategory> _randomCategories = const <FoodCategory>[];
  List<FoodCategory> _libraryCategories = const <FoodCategory>[];
  Map<String, FoodCategory> _categoriesById = const <String, FoodCategory>{};
  List<Food> _approvedFoods = const <Food>[];
  Set<String> _favoriteIds = <String>{};
  List<RandomHistoryEntry> _recentHistory = const <RandomHistoryEntry>[];
  UserProfile _profile = const UserProfile();

  FoodCategory? _selectedRandomCategory;
  RandomDrawResult? _currentDrawResult;
  int _drawRevision = 0;
  int _currentTabIndex = 0;

  bool get isInitialized => _isInitialized;
  List<FoodCategory> get randomCategories => _randomCategories;
  List<FoodCategory> get libraryCategories => _libraryCategories;
  List<Food> get approvedFoods => _approvedFoods;
  Set<String> get favoriteIds => Set<String>.unmodifiable(_favoriteIds);
  List<RandomHistoryEntry> get recentHistory => _recentHistory;
  UserProfile get profile => _profile;
  FoodCategory? get selectedRandomCategory => _selectedRandomCategory;
  RandomDrawResult? get currentDrawResult => _currentDrawResult;
  int get drawRevision => _drawRevision;
  int get currentTabIndex => _currentTabIndex;
  NutritionCalculator get nutritionCalculator => _nutritionCalculator;

  ThemeMode get themeMode => switch (_profile.themePreference) {
    AppThemePreference.system => ThemeMode.system,
    AppThemePreference.light => ThemeMode.light,
    AppThemePreference.dark => ThemeMode.dark,
  };

  List<Food> get favoriteFoods {
    return _approvedFoods
        .where((Food f) => _favoriteIds.contains(f.id))
        .toList(growable: false);
  }

  String categoryNameFor(String categoryId) {
    return _categoriesById[categoryId]?.name ?? categoryId;
  }

  String categoryShortNameFor(String categoryId) {
    return _categoriesById[categoryId]?.shortName ?? categoryId;
  }

  bool isFavorite(String foodId) => _favoriteIds.contains(foodId);

  Future<void> initialize() async {
    final List<FoodCategory> allCategories = await _foodRepository
        .getCategories();
    _randomCategories = await _foodRepository.getCategories(forRandomBar: true);
    _libraryCategories = await _foodRepository.getCategories(
      forLibraryBar: true,
    );
    _categoriesById = <String, FoodCategory>{
      for (final FoodCategory c in allCategories) c.id: c,
    };
    _approvedFoods = await _foodRepository.getApprovedFoods();
    _favoriteIds = await _userDataRepository.getFavoriteFoodIds();
    _recentHistory = await _userDataRepository.getRecentHistory();
    _profile = await _preferencesRepository.loadProfile();

    _isInitialized = true;
    await drawRandomFood(recordHistory: false);
  }

  void setTabIndex(int index) {
    if (_currentTabIndex == index) return;
    _currentTabIndex = index;
    notifyListeners();
  }

  Future<void> selectRandomCategory(FoodCategory? category) async {
    if (_selectedRandomCategory?.id == category?.id) {
      return;
    }
    _selectedRandomCategory = category;
    await drawRandomFood(recordHistory: false);
  }

  Future<RandomDrawResult> drawRandomFood({bool recordHistory = true}) async {
    final RandomDrawResult result = _foodRandomizer.draw(
      allFoods: _approvedFoods,
      profile: _profile,
      recentHistory: _recentHistory,
      category: _selectedRandomCategory,
      currentDisplayedFoodId: _currentDrawResult?.food?.id,
    );

    _currentDrawResult = result;
    _drawRevision++;

    final Food? drawn = result.food;
    if (recordHistory && drawn != null) {
      final RandomHistoryEntry entry = RandomHistoryEntry(
        foodId: drawn.id,
        categoryFilterId: _selectedRandomCategory?.id,
        drawnAt: DateTime.now().toUtc(),
      );
      _recentHistory = <RandomHistoryEntry>[
        entry,
        ..._recentHistory.take(19),
      ];
      notifyListeners();
      await _userDataRepository.recordRandomDraw(
        foodId: drawn.id,
        categoryFilterId: _selectedRandomCategory?.id,
      );
      return result;
    }

    notifyListeners();
    return result;
  }

  Future<RandomDrawResult> drawRandomFromFavorites({
    String? lastDrawnFavoriteId,
  }) async {
    final RandomDrawResult result = _foodRandomizer.draw(
      allFoods: _approvedFoods,
      profile: _profile,
      recentHistory: _recentHistory,
      restrictToFoodIds: _favoriteIds,
      currentDisplayedFoodId: lastDrawnFavoriteId,
    );
    final Food? drawn = result.food;
    if (drawn != null) {
      final RandomHistoryEntry entry = RandomHistoryEntry(
        foodId: drawn.id,
        categoryFilterId: 'favorites',
        drawnAt: DateTime.now().toUtc(),
      );
      _recentHistory = <RandomHistoryEntry>[
        entry,
        ..._recentHistory.take(19),
      ];
      notifyListeners();
      await _userDataRepository.recordRandomDraw(
        foodId: drawn.id,
        categoryFilterId: 'favorites',
      );
    }
    return result;
  }

  Future<void> toggleFavorite(String foodId) async {
    if (_favoriteIds.contains(foodId)) {
      _favoriteIds = <String>{..._favoriteIds}..remove(foodId);
      notifyListeners();
      await _userDataRepository.removeFavorite(foodId);
    } else {
      _favoriteIds = <String>{..._favoriteIds, foodId};
      notifyListeners();
      await _userDataRepository.addFavorite(foodId);
    }
  }

  Future<void> updateProfile(UserProfile updated) async {
    _profile = updated;
    await _preferencesRepository.saveProfile(updated);

    final Food? displayed = _currentDrawResult?.food;
    if (displayed != null) {
      final bool nowBlocked =
          displayed.hasAnyAllergen(updated.allergens) ||
          updated.excludedFoodIds.contains(displayed.id);
      if (nowBlocked) {
        await drawRandomFood(recordHistory: false);
        return;
      }
    }
    notifyListeners();
  }

  Future<void> completeOnboarding(UserProfile profile) async {
    await updateProfile(profile.copyWith(hasCompletedOnboarding: true));
  }

  Future<void> toggleDislikedFood(String foodId) async {
    final List<String> nextDisliked = List<String>.from(_profile.dislikedFoodIds);
    final List<String> nextExcluded = List<String>.from(_profile.excludedFoodIds);
    if (nextDisliked.contains(foodId)) {
      nextDisliked.remove(foodId);
    } else {
      nextDisliked.add(foodId);
      nextExcluded.remove(foodId);
    }
    await updateProfile(
      _profile.copyWith(
        dislikedFoodIds: nextDisliked,
        excludedFoodIds: nextExcluded,
      ),
    );
  }

  Future<void> toggleExcludedFood(String foodId) async {
    final List<String> nextExcluded = List<String>.from(_profile.excludedFoodIds);
    final List<String> nextDisliked = List<String>.from(_profile.dislikedFoodIds);
    if (nextExcluded.contains(foodId)) {
      nextExcluded.remove(foodId);
    } else {
      nextExcluded.add(foodId);
      nextDisliked.remove(foodId);
    }
    await updateProfile(
      _profile.copyWith(
        excludedFoodIds: nextExcluded,
        dislikedFoodIds: nextDisliked,
      ),
    );
  }

  Future<void> clearAllLocalData() async {
    await _userDataRepository.clearAllUserData();
    await _preferencesRepository.clearProfile();
    _favoriteIds = <String>{};
    _recentHistory = const <RandomHistoryEntry>[];
    _selectedRandomCategory = null;
    _profile = const UserProfile(hasCompletedOnboarding: true);
    await _preferencesRepository.saveProfile(_profile);
    await drawRandomFood(recordHistory: false);
  }

  Future<List<Food>> searchFoods({
    String query = '',
    FoodCategory? category,
  }) {
    return _foodRepository.searchApprovedFoods(
      query: query,
      category: category,
    );
  }

  NutritionPortionResult calculatePortion(Food food, {String? stateCode}) {
    return _nutritionCalculator.calculate(
      food: food,
      profile: _profile,
      stateCode: stateCode,
    );
  }

  DailyNutritionTargets get dailyNutritionTargets =>
      _nutritionCalculator.calculateDailyTargets(_profile);
}
