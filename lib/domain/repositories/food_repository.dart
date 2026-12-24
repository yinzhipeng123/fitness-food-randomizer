import '../entities/category.dart';
import '../entities/food.dart';

abstract class FoodRepository {
  Future<List<FoodCategory>> getCategories({
    bool? forRandomBar,
    bool? forLibraryBar,
  });

  Future<List<Food>> getApprovedFoods();

  Future<Food?> getFoodById(String id);

  Future<List<Food>> searchApprovedFoods({
    String query = '',
    FoodCategory? category,
  });
}
