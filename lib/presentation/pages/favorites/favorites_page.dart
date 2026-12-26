import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/entities/food.dart';
import '../../../domain/entities/nutrition_portion_result.dart';
import '../../../domain/services/food_randomizer.dart';
import '../../controllers/app_controller.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/food_image.dart';
import '../detail/food_detail_page.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  String? _lastDrawnFavId;

  Future<void> _drawFromFavorites() async {
    HapticFeedback.lightImpact();
    final RandomDrawResult result = await widget.controller
        .drawRandomFromFavorites(lastDrawnFavoriteId: _lastDrawnFavId);
    if (!mounted) return;
    if (result.isEmpty || result.food == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.emptyMessage ?? '收藏中暂无可抽取的食材')),
      );
      return;
    }

    final Food picked = result.food!;
    _lastDrawnFavId = picked.id;
    final NutritionPortionResult portion = widget.controller.calculatePortion(
      picked,
    );

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        final ThemeData theme = Theme.of(sheetContext);
        final ColorScheme scheme = theme.colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('从收藏中为你抽中', style: theme.textTheme.bodySmall),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    SizedBox(
                      width: 68,
                      height: 68,
                      child: FoodImage(
                        food: picked,
                        categoryLabel: widget.controller.categoryShortNameFor(
                          picked.primaryCategoryId,
                        ),
                        borderRadius: 14,
                        compact: true,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            picked.nameZh,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            picked.oneLineBenefit,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    portion.singleServingSummary,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _drawFromFavorites();
                        },
                        child: const Text('再抽一个'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => FoodDetailPage(
                                controller: widget.controller,
                                food: picked,
                              ),
                            ),
                          );
                        },
                        child: const Text('了解营养'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (BuildContext context, _) {
        final ThemeData theme = Theme.of(context);
        final ColorScheme scheme = theme.colorScheme;
        final List<Food> favorites = widget.controller.favoriteFoods;

        return SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('我的收藏', style: theme.textTheme.headlineMedium),
                    const SizedBox(height: 4),
                    Text(
                      favorites.isEmpty
                          ? '收藏你常买常吃的健康食材，随时从中随机挑选'
                          : '已收藏 ${favorites.length} 种健康食材（仅保存在本机）',
                      style: theme.textTheme.bodyMedium,
                    ),
                    if (favorites.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: const Key('favorites_random_button'),
                          onPressed: _drawFromFavorites,
                          icon: const Icon(Icons.shuffle_rounded),
                          label: const Text('从收藏中随机抽一个'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: favorites.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        children: <Widget>[
                          EmptyStateView(
                            icon: Icons.favorite_outline_rounded,
                            title: '还没有收藏食材',
                            message: '在「随机」或「食材库」中点击红心收藏，即可在这里快速查看并专属随机抽取。',
                            primaryLabel: '去随机发现一个',
                            onPrimaryTap: () =>
                                widget.controller.setTabIndex(0),
                            secondaryLabel: '浏览全部食材库',
                            onSecondaryTap: () =>
                                widget.controller.setTabIndex(1),
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        itemCount: favorites.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (BuildContext context, int index) {
                          final Food food = favorites[index];
                          final NutritionPortionResult portion = widget
                              .controller
                              .calculatePortion(food);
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
                                      width: 72,
                                      height: 72,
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
                                                tooltip: '取消收藏',
                                                onPressed: () => widget
                                                    .controller
                                                    .toggleFavorite(food.id),
                                                icon: Icon(
                                                  Icons.favorite_rounded,
                                                  color: scheme.error,
                                                ),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            '$categoryName · ${portion.singleServingSummary}',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                  color: scheme.primary,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            food.oneLineBenefit,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodyMedium,
                                          ),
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
