import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/number_formatters.dart';
import '../../../domain/entities/food.dart';
import '../../../domain/entities/food_nutrition_state.dart';
import '../../../domain/entities/nutrition_portion_result.dart';
import '../../controllers/app_controller.dart';
import '../../widgets/food_image.dart';
import '../../widgets/nutrition_table_card.dart';

class FoodDetailPage extends StatefulWidget {
  const FoodDetailPage({
    super.key,
    required this.controller,
    required this.food,
  });

  final AppController controller;
  final Food food;

  @override
  State<FoodDetailPage> createState() => _FoodDetailPageState();
}

class _FoodDetailPageState extends State<FoodDetailPage> {
  late String _selectedStateCode;

  @override
  void initState() {
    super.initState();
    _selectedStateCode = widget.food.defaultStateCode;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (BuildContext context, _) {
        final ThemeData theme = Theme.of(context);
        final ColorScheme scheme = theme.colorScheme;
        final Food food = widget.food;
        final FoodNutritionState activeState = food.stateByCode(
          _selectedStateCode,
        );
        final NutritionPortionResult portion = widget.controller
            .calculatePortion(food, stateCode: _selectedStateCode);
        final bool isFav = widget.controller.isFavorite(food.id);
        final bool isDisliked = widget.controller.profile.dislikedFoodIds
            .contains(food.id);
        final bool isExcluded = widget.controller.profile.excludedFoodIds
            .contains(food.id);
        final String categoryName = widget.controller.categoryNameFor(
          food.primaryCategoryId,
        );

        return Scaffold(
          appBar: AppBar(
            title: Text(food.nameZh),
            actions: <Widget>[
              IconButton(
                tooltip: isFav ? '取消收藏' : '收藏食材',
                onPressed: () => widget.controller.toggleFavorite(food.id),
                icon: Icon(
                  isFav
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: isFav ? scheme.error : scheme.onSurface,
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: <Widget>[
                // 1. Photo & identity header
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: FoodImage(
                    food: food,
                    categoryLabel: categoryName,
                    borderRadius: 24,
                  ),
                ),
                const SizedBox(height: 18),
                Text(food.nameZh, style: theme.textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  '${food.nameEn} · 可食部位：${food.ediblePart}',
                  style: theme.textTheme.bodyMedium,
                ),
                if (food.aliases.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    '常见别名：${food.aliases.join('、')}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 14),

                // 2. Category & nutrition tags
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    _TagChip(
                      label: categoryName,
                      background: scheme.primaryContainer,
                      foreground: scheme.onPrimaryContainer,
                      bold: true,
                    ),
                    for (final String tag in food.nutritionTags)
                      _TagChip(
                        label: AppConstants.nutritionTagLabel(tag),
                        background: scheme.secondaryContainer,
                        foreground: scheme.onSecondaryContainer,
                      ),
                  ],
                ),
                const SizedBox(height: 20),

                // 3. Personalized reference portion card with raw/cooked switch
                _PortionSectionCard(
                  food: food,
                  activeState: activeState,
                  portion: portion,
                  controller: widget.controller,
                  onSelectState: (String code) {
                    setState(() {
                      _selectedStateCode = code;
                    });
                  },
                ),
                const SizedBox(height: 16),

                // 4. Why recommended (dynamically tailored to goal & serving nutrients)
                _InfoSectionCard(
                  icon: Icons.verified_outlined,
                  title: '为什么推荐吃它？',
                  body: portion.guidance.whyRecommended,
                ),
                const SizedBox(height: 14),

                // 5. Body benefits (grounded in food micronutrients + user context)
                _InfoSectionCard(
                  icon: Icons.favorite_outline_rounded,
                  title: '对身体的实际好处',
                  body: portion.guidance.bodyBenefits,
                ),
                const SizedBox(height: 14),

                // 6. Goal-driven fitness value
                _InfoSectionCard(
                  icon: Icons.fitness_center_rounded,
                  title:
                      '对当前健身目标的价值（${widget.controller.profile.fitnessGoal.label}）',
                  body: portion.guidance.goalFitnessValue,
                ),
                const SizedBox(height: 14),

                // 7. Per 100g nutrition + key micronutrients
                NutritionTableCard.per100g(activeState),
                const SizedBox(height: 14),
                _MicronutrientCard(food: food),
                const SizedBox(height: 14),

                // 8. Nutrition scaled to recommended portion
                NutritionTableCard.forPortion(portion),
                const SizedBox(height: 14),

                // 9. Simple eating suggestions (non-recipe)
                _InfoSectionCard(
                  icon: Icons.restaurant_outlined,
                  title: '怎么吃比较健康（单食材建议）',
                  body: food.eatingSuggestions,
                ),
                const SizedBox(height: 14),

                // 10. Precautions & allergens
                _PrecautionsCard(food: food),
                const SizedBox(height: 14),

                // Preference quick toggles (Dislike / Exclude)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('随机推荐偏好设置', style: theme.textTheme.titleMedium),
                        const SizedBox(height: 6),
                        Text(
                          '「不喜欢」会大幅降低抽中概率；「排除」后将完全不出现在随机结果中。',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: <Widget>[
                            FilterChip(
                              selected: isDisliked,
                              label: Text(isDisliked ? '已标记不喜欢' : '标记为不喜欢'),
                              onSelected: (_) =>
                                  widget.controller.toggleDislikedFood(food.id),
                            ),
                            FilterChip(
                              selected: isExcluded,
                              label: Text(isExcluded ? '已排除出随机' : '彻底排除此食材'),
                              onSelected: (_) =>
                                  widget.controller.toggleExcludedFood(food.id),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 11. Data source & verification date
                Card(
                  color: scheme.surfaceContainerLow,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('数据来源与核验记录', style: theme.textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Text(
                          '营养参考：${food.dataSource}',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '数据版本：${food.dataVersion}  ·  最近核验日期：${food.lastVerifiedDate}',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '图片来源与许可：${food.imageLicense}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PortionSectionCard extends StatelessWidget {
  const _PortionSectionCard({
    required this.food,
    required this.activeState,
    required this.portion,
    required this.controller,
    required this.onSelectState,
  });

  final Food food;
  final FoodNutritionState activeState;
  final NutritionPortionResult portion;
  final AppController controller;
  final ValueChanged<String> onSelectState;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final FoodNutritionState defaultState = food.defaultState;

    String? conversionHint;
    if (food.states.length > 1 &&
        activeState.stateCode != defaultState.stateCode) {
      final double converted = controller.nutritionCalculator.convertWeight(
        portion.recommendedGrams,
        from: activeState,
        to: defaultState,
      );
      conversionHint =
          '生熟换算参考：约 ${NumberFormatters.formatGrams(portion.recommendedGrams)}（${activeState.weightBasisLabel}）'
          ' ≈ ${NumberFormatters.formatGrams(converted)}（${defaultState.weightBasisLabel}）';
    } else if (food.states.length > 1) {
      final FoodNutritionState other = food.states.firstWhere(
        (FoodNutritionState s) => s.stateCode != activeState.stateCode,
      );
      final double converted = controller.nutritionCalculator.convertWeight(
        portion.recommendedGrams,
        from: activeState,
        to: other,
      );
      conversionHint =
          '生熟换算参考：约 ${NumberFormatters.formatGrams(portion.recommendedGrams)}（${activeState.weightBasisLabel}）'
          ' ≈ ${NumberFormatters.formatGrams(converted)}（${other.weightBasisLabel}）';
    }

    return Card(
      color: scheme.primaryContainer.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.scale_outlined, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '个性化单次参考食用量',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              portion.singleServingSummary,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '计算中位参考：约 ${NumberFormatters.formatGrams(portion.recommendedGrams)}（${activeState.stateLabel}）',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurface,
              ),
            ),
            if (food.states.length > 1) ...<Widget>[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final FoodNutritionState st in food.states)
                    ChoiceChip(
                      label: Text(st.weightBasisLabel),
                      selected: st.stateCode == activeState.stateCode,
                      onSelected: (_) => onSelectState(st.stateCode),
                    ),
                ],
              ),
            ],
            if (conversionHint != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(conversionHint, style: theme.textTheme.bodySmall),
            ],
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.surface.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '你的全天营养参考（${portion.dailyTargets.goal.label}）：'
                    '${portion.dailyTargets.energyMinKcal.round()}–${portion.dailyTargets.energyMaxKcal.round()} kcal · '
                    '蛋白 ${portion.dailyTargets.proteinGrams.round()} g · '
                    '脂肪 ${portion.dailyTargets.fatGrams.round()} g · '
                    '碳水 ${portion.dailyTargets.carbsGrams.round()} g',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    portion.dailyReferenceGuidance,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            if (portion.limitations.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    for (final String note in portion.limitations)
                      Text(
                        '• $note',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onTertiaryContainer,
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            Theme(
              data: theme.copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(top: 4),
                title: Text(
                  '查看透明计算依据',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                children: <Widget>[
                  for (final String step in portion.explanationSteps)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '• $step',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    '公式依据：${portion.dailyTargets.formulaReference}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    portion.disclaimer,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoSectionCard extends StatelessWidget {
  const _InfoSectionCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(icon, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
              ],
            ),
            const SizedBox(height: 10),
            Text(body, style: theme.textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}

class _MicronutrientCard extends StatelessWidget {
  const _MicronutrientCard({required this.food});

  final Food food;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('关键维生素、矿物质与特色成分', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            _NutrientGroupRow(label: '主要维生素', items: food.keyVitamins),
            const SizedBox(height: 10),
            _NutrientGroupRow(label: '主要矿物质', items: food.keyMinerals),
            const SizedBox(height: 10),
            _NutrientGroupRow(label: '特色营养成分', items: food.featuredNutrients),
          ],
        ),
      ),
    );
  }
}

class _NutrientGroupRow extends StatelessWidget {
  const _NutrientGroupRow({required this.label, required this.items});

  final String label;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: theme.textTheme.bodySmall),
        const SizedBox(height: 6),
        if (items.isEmpty)
          Text('暂无数据', style: theme.textTheme.bodyMedium)
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final String item in items)
                _TagChip(
                  label: item,
                  background: scheme.secondaryContainer,
                  foreground: scheme.onSecondaryContainer,
                ),
            ],
          ),
      ],
    );
  }
}

class _PrecautionsCard extends StatelessWidget {
  const _PrecautionsCard({required this.food});

  final Food food;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.info_outline_rounded,
                  size: 20,
                  color: scheme.tertiary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('食用注意事项与过敏原', style: theme.textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (food.allergens.isNotEmpty) ...<Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final String code in food.allergens)
                    _TagChip(
                      label: '常见过敏原：${AppConstants.allergenLabel(code)}',
                      background: scheme.errorContainer,
                      foreground: scheme.onErrorContainer,
                      bold: true,
                    ),
                ],
              ),
              const SizedBox(height: 10),
            ] else ...<Widget>[
              _TagChip(
                label: '不含本应用预设常见过敏原',
                background: scheme.primaryContainer,
                foreground: scheme.onPrimaryContainer,
              ),
              const SizedBox(height: 10),
            ],
            Text(food.precautions, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 10),
            Text(
              AppConstants.standardNutritionDisclaimer,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.label,
    required this.background,
    required this.foreground,
    this.bold = false,
  });

  final String label;
  final Color background;
  final Color foreground;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          color: foreground,
        ),
      ),
    );
  }
}
