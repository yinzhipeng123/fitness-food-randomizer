import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_constants.dart';
import '../../../domain/entities/food.dart';
import '../../../domain/entities/nutrition_portion_result.dart';
import '../../../domain/services/food_randomizer.dart';
import '../../controllers/app_controller.dart';
import '../../widgets/category_filter_bar.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/food_image.dart';
import '../detail/food_detail_page.dart';

class RandomHomePage extends StatelessWidget {
  const RandomHomePage({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final ThemeData theme = Theme.of(context);
        final ColorScheme scheme = theme.colorScheme;
        final RandomDrawResult? drawResult = controller.currentDrawResult;
        final Food? currentFood = drawResult?.food;
        final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

        return SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('今天吃什么？', style: theme.textTheme.headlineMedium),
                          const SizedBox(height: 4),
                          Text(
                            AppConstants.appSubtitle,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => controller.setTabIndex(3),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${controller.profile.fitnessGoal.label} · '
                          '${controller.profile.weightKg.toStringAsFixed(0)}kg',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Database-driven category filter pills
              CategoryFilterBar(
                categories: controller.randomCategories,
                selectedCategoryId: controller.selectedRandomCategory?.id,
                onSelected: (category) =>
                    controller.selectRandomCategory(category),
              ),
              const SizedBox(height: 14),

              // Main scrollable hero card area
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 14),
                  child: AnimatedSwitcher(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 550),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder:
                        (Widget child, Animation<double> animation) {
                          if (reduceMotion) return child;
                          final Animation<Offset> slide = Tween<Offset>(
                            begin: const Offset(0, 0.04),
                            end: Offset.zero,
                          ).animate(animation);
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: slide,
                              child: child,
                            ),
                          );
                        },
                    child: currentFood == null
                        ? KeyedSubtree(
                            key: ValueKey<String>(
                              'empty_${controller.selectedRandomCategory?.id ?? 'all'}_${controller.drawRevision}',
                            ),
                            child: EmptyStateView(
                              icon: Icons.filter_alt_off_outlined,
                              title: '当前分类没有可推荐的食材',
                              message:
                                  drawResult?.emptyMessage ??
                                  '该分类下的食材可能已被过敏原或排除设置过滤，可以切换分类或调整个人偏好。',
                              primaryLabel:
                                  controller.selectedRandomCategory != null
                                  ? '切换到「全部」分类'
                                  : null,
                              onPrimaryTap:
                                  controller.selectedRandomCategory != null
                                  ? () => controller.selectRandomCategory(null)
                                  : null,
                              secondaryLabel: '前往「我的」调整过滤项',
                              onSecondaryTap: () => controller.setTabIndex(3),
                            ),
                          )
                        : KeyedSubtree(
                            key: ValueKey<String>(
                              'food_${currentFood.id}_rev_${controller.drawRevision}',
                            ),
                            child: _FoodHeroCard(
                              food: currentFood,
                              categoryName: controller.categoryNameFor(
                                currentFood.primaryCategoryId,
                              ),
                              portion: controller.calculatePortion(currentFood),
                              onTapDetail: () =>
                                  _openDetail(context, currentFood),
                            ),
                          ),
                  ),
                ),
              ),

              // Bottom action dock (interruptible at any time)
              Container(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  border: Border(
                    top: BorderSide(color: scheme.outlineVariant, width: 1),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('random_draw_button'),
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          controller.drawRandomFood();
                        },
                        icon: const Icon(Icons.shuffle_rounded),
                        label: const Text('随机一个'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('home_favorite_button'),
                            onPressed: currentFood == null
                                ? null
                                : () {
                                    HapticFeedback.selectionClick();
                                    controller.toggleFavorite(currentFood.id);
                                  },
                            icon: Icon(
                              currentFood != null &&
                                      controller.isFavorite(currentFood.id)
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 19,
                              color: currentFood != null &&
                                      controller.isFavorite(currentFood.id)
                                  ? scheme.error
                                  : null,
                            ),
                            label: Text(
                              currentFood != null &&
                                      controller.isFavorite(currentFood.id)
                                  ? '已收藏'
                                  : '收藏',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('home_detail_button'),
                            onPressed: currentFood == null
                                ? null
                                : () => _openDetail(context, currentFood),
                            icon: const Icon(
                              Icons.menu_book_outlined,
                              size: 19,
                            ),
                            label: const Text(
                              '了解营养',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openDetail(BuildContext context, Food food) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FoodDetailPage(controller: controller, food: food),
      ),
    );
  }
}

class _FoodHeroCard extends StatelessWidget {
  const _FoodHeroCard({
    required this.food,
    required this.categoryName,
    required this.portion,
    required this.onTapDetail,
  });

  final Food food;
  final String categoryName;
  final NutritionPortionResult portion;
  final VoidCallback onTapDetail;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTapDetail,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AspectRatio(
                aspectRatio: 16 / 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    FoodImage(
                      food: food,
                      categoryLabel: categoryName,
                      borderRadius: 16,
                    ),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surface.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          categoryName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      food.nameZh,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    food.defaultState.weightBasisLabel,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                food.oneLineBenefit,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(
                          Icons.scale_outlined,
                          size: 18,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            portion.singleServingSummary,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '单一健康食材单次估算，不代表完整一餐 · 点击「了解营养」查看完整依据',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (food.nutritionTags.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    for (final String tag in food.nutritionTags.take(4))
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          AppConstants.nutritionTagLabel(tag),
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSecondaryContainer,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
