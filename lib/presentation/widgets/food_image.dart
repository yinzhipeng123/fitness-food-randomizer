import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/food.dart';

class FoodImage extends StatelessWidget {
  const FoodImage({
    super.key,
    required this.food,
    required this.categoryLabel,
    this.borderRadius = 20,
    this.compact = false,
  });

  final Food food;
  final String categoryLabel;
  final double borderRadius;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool isDark = scheme.brightness == Brightness.dark;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(
            food.imagePath,
            fit: BoxFit.cover,
            errorBuilder:
                (BuildContext context, Object error, StackTrace? stackTrace) {
                  return Image.asset(
                    AppConstants.placeholderImagePath,
                    fit: BoxFit.cover,
                  );
                },
          ),
          if (!food.hasDedicatedPhoto)
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isDark
                      ? <Color>[
                          const Color(0xFF1C2721).withValues(alpha: 0.72),
                          const Color(0xFF141C18).withValues(alpha: 0.88),
                        ]
                      : <Color>[
                          Colors.white.withValues(alpha: 0.14),
                          const Color(0xFF1D2420).withValues(alpha: 0.08),
                        ],
                ),
              ),
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(compact ? 6 : 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        food.nameZh,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: compact ? 13 : 22,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? scheme.onSurface
                              : const Color(0xFF21362B),
                          letterSpacing: compact ? 0 : 1.0,
                        ),
                      ),
                      if (!compact) ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          food.nameEn,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: isDark
                                ? scheme.onSurfaceVariant
                                : const Color(0xFF4F665A),
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          if (!compact && !food.hasDedicatedPhoto)
            Positioned(
              right: 12,
              bottom: 10,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.surface.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: scheme.outline),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  child: Text(
                    '$categoryLabel · 占位图',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
