import 'package:flutter/material.dart';

import '../../core/utils/number_formatters.dart';
import '../../domain/entities/food_nutrition_state.dart';
import '../../domain/entities/nutrition_portion_result.dart';

class NutritionTableCard extends StatelessWidget {
  const NutritionTableCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.energyKcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    required this.fiberG,
  });

  factory NutritionTableCard.per100g(FoodNutritionState state) {
    return NutritionTableCard(
      title: '每 100 g 营养成分',
      subtitle: '口径：${state.stateLabel}',
      energyKcal: state.energyKcal,
      proteinG: state.proteinG,
      fatG: state.fatG,
      carbsG: state.carbsG,
      fiberG: state.fiberG,
    );
  }

  factory NutritionTableCard.forPortion(NutritionPortionResult portion) {
    final NutritionAmount amount = portion.estimatedNutrients;
    return NutritionTableCard(
      title: '按建议份量折算（约 ${NumberFormatters.formatGrams(amount.grams)}）',
      subtitle: '口径：${portion.state.stateLabel} · 仅为单食材估算值',
      energyKcal: amount.energyKcal,
      proteinG: amount.proteinG,
      fatG: amount.fatG,
      carbsG: amount.carbsG,
      fiberG: amount.fiberG,
    );
  }

  final String title;
  final String subtitle;
  final double? energyKcal;
  final double? proteinG;
  final double? fatG;
  final double? carbsG;
  final double? fiberG;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    final List<_NutrientRowData> rows = <_NutrientRowData>[
      _NutrientRowData(
        label: '能量',
        value: NumberFormatters.formatNullableNumber(
          energyKcal,
          unit: 'kcal',
          decimals: 0,
        ),
      ),
      _NutrientRowData(
        label: '蛋白质',
        value: NumberFormatters.formatNullableNumber(proteinG, unit: 'g'),
        highlight: true,
      ),
      _NutrientRowData(
        label: '脂肪',
        value: NumberFormatters.formatNullableNumber(fatG, unit: 'g'),
      ),
      _NutrientRowData(
        label: '碳水化合物',
        value: NumberFormatters.formatNullableNumber(carbsG, unit: 'g'),
      ),
      _NutrientRowData(
        label: '膳食纤维',
        value: NumberFormatters.formatNullableNumber(fiberG, unit: 'g'),
      ),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(subtitle, style: theme.textTheme.bodySmall),
            const SizedBox(height: 14),
            for (int i = 0; i < rows.length; i++) ...<Widget>[
              if (i > 0) const Divider(height: 18),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      rows[i].label,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Text(
                    rows[i].value,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: rows[i].highlight
                          ? FontWeight.w700
                          : FontWeight.w600,
                      color: rows[i].highlight
                          ? scheme.primary
                          : scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NutrientRowData {
  const _NutrientRowData({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;
}
