import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Destination metadata for [FloatingNavBar].
class FloatingNavItem {
  const FloatingNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Floating rounded navigation capsule with a luminous pill that slides and
/// stretches smoothly across tabs in sync with a [PageView], plus light haptics.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    this.pagePosition = 0.0,
    this.pagePositionListenable,
    required this.onItemSelected,
  });

  final List<FloatingNavItem> items;
  final int selectedIndex;

  /// Continuous fractional page index (`0.0 .. items.length - 1`) used when
  /// [pagePositionListenable] is not provided.
  final double pagePosition;

  /// Optional [ValueListenable] driven directly by a [PageController] so
  /// swiping repaints only [FloatingNavBar] without rebuilding the parent shell.
  final ValueListenable<double>? pagePositionListenable;

  final ValueChanged<int> onItemSelected;

  Widget _buildNavTrack(
    BuildContext context, {
    required double rawPagePosition,
    required bool disableAnimations,
    required bool isDark,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketThemeTokens.of(context);

    final clampedPos = disableAnimations
        ? selectedIndex.toDouble()
        : rawPagePosition.clamp(0.0, (items.length - 1).toDouble());

    return LayoutBuilder(
      builder: (context, constraints) {
        final count = items.length;
        final slotWidth = constraints.maxWidth / count;

        // Elastic stretching math: the leading edge reaches ahead
        // faster while the trailing edge catches up cleanly, creating
        // a tactile liquid pill stretch mid-transition.
        final baseIndex = clampedPos.floor().clamp(0, count - 1);
        final frac = (clampedPos - baseIndex).clamp(0.0, 1.0);
        final leadT = frac == 0.0 ? 0.0 : math.pow(frac, 0.58).toDouble();
        final trailT = frac == 0.0 ? 0.0 : math.pow(frac, 1.75).toDouble();

        final pillLeft = (baseIndex + trailT) * slotWidth;
        final pillRight = (baseIndex + 1 + leadT) * slotWidth;
        final pillWidth =
            (pillRight - pillLeft).clamp(slotWidth, constraints.maxWidth);

        return Stack(
          children: [
            Positioned(
              left: pillLeft,
              top: 0,
              bottom: 0,
              width: pillWidth,
              child: DecoratedBox(
                key: const Key('floating_nav_pill'),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? [
                            colors.primary.withValues(alpha: 0.28),
                            colors.primaryContainer.withValues(alpha: 0.90),
                          ]
                        : [
                            colors.primary,
                            const Color(0xFF149184),
                          ],
                  ),
                  border: isDark
                      ? Border.all(
                          color: tokens.glowAccent.withValues(alpha: 0.35),
                        )
                      : null,
                  boxShadow: [
                    BoxShadow(
                      color: tokens.glowAccent.withValues(
                        alpha: isDark ? 0.22 : 0.24,
                      ),
                      blurRadius: 10,
                      spreadRadius: -2,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
              ),
            ),
            Row(
              children: [
                for (var i = 0; i < count; i++)
                  Expanded(
                    child: _FloatingNavTabButton(
                      key: Key('nav_tab_$i'),
                      item: items[i],
                      selectionProgress:
                          (1.0 - (clampedPos - i).abs()).clamp(0.0, 1.0),
                      isSelected: selectedIndex == i,
                      isDark: isDark,
                      disableAnimations: disableAnimations,
                      onTap: () {
                        if (i != selectedIndex) {
                          HapticFeedback.selectionClick();
                        }
                        onItemSelected(i);
                      },
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = PocketThemeTokens.of(context);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final isDark = theme.brightness == Brightness.dark;
    final listenable = pagePositionListenable;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        child: RepaintBoundary(
          child: Container(
            height: 68,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark
                    ? [
                        const Color(0xF51A2B28),
                        tokens.navBarBackground,
                      ]
                    : [
                        const Color(0xFAFFFFFF),
                        const Color(0xF5F2F8F6),
                      ],
              ),
              border: Border.all(
                color: isDark
                    ? tokens.glowAccent.withValues(alpha: 0.20)
                    : tokens.cardBorder.withValues(alpha: 0.95),
              ),
              boxShadow: [
                BoxShadow(
                  color: tokens.navBarShadow,
                  blurRadius: 20,
                  spreadRadius: -4,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: listenable != null && !disableAnimations
                  ? ValueListenableBuilder<double>(
                      valueListenable: listenable,
                      builder: (context, livePosition, _) => _buildNavTrack(
                        context,
                        rawPagePosition: livePosition,
                        disableAnimations: disableAnimations,
                        isDark: isDark,
                      ),
                    )
                  : _buildNavTrack(
                      context,
                      rawPagePosition: pagePosition,
                      disableAnimations: disableAnimations,
                      isDark: isDark,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingNavTabButton extends StatelessWidget {
  const _FloatingNavTabButton({
    super.key,
    required this.item,
    required this.selectionProgress,
    required this.isSelected,
    required this.isDark,
    required this.disableAnimations,
    required this.onTap,
  });

  final FloatingNavItem item;
  final double selectionProgress;
  final bool isSelected;
  final bool isDark;
  final bool disableAnimations;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final activeColor = isDark ? colors.onPrimaryContainer : colors.onPrimary;
    final inactiveColor = colors.onSurfaceVariant;
    final effectiveColor =
        Color.lerp(inactiveColor, activeColor, selectionProgress)!;

    final scale = disableAnimations ? 1.0 : 0.96 + (0.06 * selectionProgress);

    return Semantics(
      selected: isSelected,
      button: true,
      label: item.label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          splashColor: colors.primary.withValues(alpha: 0.10),
          highlightColor: Colors.transparent,
          onTap: onTap,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Transform.scale(
                scale: scale,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        selectionProgress > 0.5 ? item.selectedIcon : item.icon,
                        size: 20,
                        color: effectiveColor,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        item.label,
                        maxLines: 1,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: effectiveColor,
                          fontWeight: selectionProgress > 0.5
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
