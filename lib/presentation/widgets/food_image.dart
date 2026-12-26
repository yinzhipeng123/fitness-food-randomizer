import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/food.dart';

/// Displays an offline food photography asset (WebP) with memory-conscious
/// decoding (`cacheWidth`) and guaranteed graceful fallback when an image is
/// absent or fails to load.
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
    final int decodeWidth = compact ? 256 : 960;

    if (!food.hasDedicatedPhoto) {
      return _buildPlaceholderView(scheme: scheme, isDark: isDark);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: ColoredBox(
        color: scheme.surfaceContainer,
        child: Image.asset(
          food.imageAsset,
          fit: BoxFit.cover,
          cacheWidth: decodeWidth,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          semanticLabel: '${food.nameZh}食材照片',
          errorBuilder:
              (BuildContext context, Object error, StackTrace? stackTrace) {
                return _buildPlaceholderView(
                  scheme: scheme,
                  isDark: isDark,
                  isErrorFallback: true,
                );
              },
        ),
      ),
    );
  }

  Widget _buildPlaceholderView({
    required ColorScheme scheme,
    required bool isDark,
    bool isErrorFallback = false,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Stack(
        key: Key('food_image_fallback_${food.id}'),
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(
            AppConstants.placeholderImagePath,
            fit: BoxFit.cover,
            cacheWidth: compact ? 256 : 960,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => ColoredBox(
              color: isDark
                  ? const Color(0xFF1E2923)
                  : const Color(0xFFF0EBE0),
            ),
          ),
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
                      maxLines: compact ? 2 : 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: compact ? 12 : 22,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? scheme.onSurface
                            : const Color(0xFF21362B),
                        letterSpacing: compact ? 0 : 0.8,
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
          if (!compact)
            Positioned(
              right: 12,
              bottom: 10,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.surface.withValues(alpha: 0.90),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: scheme.outline),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  child: Text(
                    isErrorFallback
                        ? '$categoryLabel · 默认图'
                        : '$categoryLabel · 占位图',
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
