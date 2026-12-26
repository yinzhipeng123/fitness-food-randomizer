import 'package:flutter/material.dart';

import '../../../core/utils/number_formatters.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/food.dart';
import '../../controllers/app_controller.dart';
import '../../widgets/category_filter_bar.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/food_image.dart';
import '../detail/food_detail_page.dart';

class FoodLibraryPage extends StatefulWidget {
  const FoodLibraryPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<FoodLibraryPage> createState() => _FoodLibraryPageState();
}

class _FoodLibraryPageState extends State<FoodLibraryPage> {
  final TextEditingController _searchController = TextEditingController();
  FoodCategory? _selectedCategory;
  List<Food> _results = const <Food>[];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _results = widget.controller.approvedFoods;
    _runSearch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _runSearch() async {
    setState(() => _loading = true);
    final List<Food> matched = await widget.controller.searchFoods(
      query: _searchController.text,
      category: _selectedCategory,
    );
    if (!mounted) return;
    setState(() {
      _results = matched;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (BuildContext context, _) {
        final ThemeData theme = Theme.of(context);
        final ColorScheme scheme = theme.colorScheme;

        return SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('健康食材库', style: theme.textTheme.headlineMedium),
                    const SizedBox(height: 4),
                    Text(
                      '已核验收录 ${widget.controller.approvedFoods.length} 种单品健康食材，支持中文名与别名搜索',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('library_search_field'),
                      controller: _searchController,
                      onChanged: (_) => _runSearch(),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: '搜索食材名称或别名（如：鸡脯肉、地瓜、覆盆子）',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchController.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: '清空搜索',
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () {
                                  _searchController.clear();
                                  _runSearch();
                                },
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              CategoryFilterBar(
                categories: widget.controller.libraryCategories,
                selectedCategoryId: _selectedCategory?.id,
                onSelected: (FoodCategory? cat) {
                  setState(() => _selectedCategory = cat);
                  _runSearch();
                },
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                child: Text(
                  _loading ? '正在检索...' : '共 ${_results.length} 种匹配食材',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              Expanded(
                child: _results.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(20),
                        children: <Widget>[
                          EmptyStateView(
                            icon: Icons.search_off_rounded,
                            title: '未找到匹配的食材',
                            message: '可以尝试更换关键词或别名，或切换回「全部」分类浏览。',
                            primaryLabel: '重置筛选条件',
                            onPrimaryTap: () {
                              _searchController.clear();
                              setState(() => _selectedCategory = null);
                              _runSearch();
                            },
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                        itemCount: _results.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (BuildContext context, int index) {
                          final Food food = _results[index];
                          final bool isFav = widget.controller.isFavorite(
                            food.id,
                          );
                          final bool hasUserAllergen = food.hasAnyAllergen(
                            widget.controller.profile.allergens,
                          );
                          final bool isExcluded = widget
                              .controller
                              .profile
                              .excludedFoodIds
                              .contains(food.id);
                          final String categoryName = widget.controller
                              .categoryShortNameFor(food.primaryCategoryId);

                          return Card(
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => FoodDetailPage(
                                      controller: widget.controller,
                                      food: food,
                                    ),
                                  ),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    SizedBox(
                                      width: 78,
                                      height: 78,
                                      child: FoodImage(
                                        food: food,
                                        categoryLabel: categoryName,
                                        borderRadius: 14,
                                        compact: true,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: <Widget>[
                                              Expanded(
                                                child: Padding(
                                                  padding: const EdgeInsets.only(
                                                    top: 6,
                                                  ),
                                                  child: Text(
                                                    food.nameZh,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: theme
                                                        .textTheme
                                                        .titleMedium,
                                                  ),
                                                ),
                                              ),
                                              IconButton(
                                                visualDensity:
                                                    VisualDensity.compact,
                                                tooltip: isFav ? '取消收藏' : '收藏',
                                                onPressed: () => widget
                                                    .controller
                                                    .toggleFavorite(food.id),
                                                icon: Icon(
                                                  isFav
                                                      ? Icons.favorite_rounded
                                                      : Icons
                                                          .favorite_border_rounded,
                                                  color: isFav
                                                      ? scheme.error
                                                      : scheme.onSurfaceVariant,
                                                  size: 22,
                                                ),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            '$categoryName · 每100g 约 '
                                            '${NumberFormatters.formatNullableNumber(food.defaultState.energyKcal, unit: 'kcal', decimals: 0)} · '
                                            '蛋白 ${NumberFormatters.formatNullableNumber(food.defaultState.proteinG, unit: 'g')}',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodySmall,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            food.oneLineBenefit,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodyMedium,
                                          ),
                                          if (hasUserAllergen || isExcluded) ...<Widget>[
                                            const SizedBox(height: 6),
                                            Text(
                                              hasUserAllergen
                                                  ? '含已设置的过敏原（随机时自动跳过）'
                                                  : '已排除出随机推荐',
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                    color: scheme.error,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
