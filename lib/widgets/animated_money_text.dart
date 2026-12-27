import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Smoothly animates whole-number monetary values using [IntTween] and
/// tabular numerals so totals never jitter horizontally.
class AnimatedMoneyText extends StatelessWidget {
  const AnimatedMoneyText({
    super.key,
    required this.amountMinor,
    required this.currency,
    this.hideMoney = false,
    this.style,
    this.duration = const Duration(milliseconds: 360),
    this.curve = Curves.easeOutCubic,
    this.animateOnMount = false,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final int amountMinor;
  final AppCurrency currency;
  final bool hideMoney;
  final TextStyle? style;
  final Duration duration;
  final Curve curve;
  final bool animateOnMount;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final effectiveStyle = AppTheme.tabularFigures(style);

    return AnimatedSwitcher(
      duration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: hideMoney
          ? Text(
              MoneyFormatter.maskedPlaceholder,
              key: const ValueKey<bool>(true),
              style: effectiveStyle,
              textAlign: textAlign,
              maxLines: maxLines,
              overflow: overflow,
            )
          : TweenAnimationBuilder<int>(
              key: const ValueKey<bool>(false),
              tween: IntTween(
                begin: animateOnMount && !disableAnimations ? 0 : amountMinor,
                end: amountMinor,
              ),
              duration: disableAnimations ? Duration.zero : duration,
              curve: curve,
              builder: (context, value, _) {
                return Text(
                  MoneyFormatter.format(value, currency),
                  style: effectiveStyle,
                  textAlign: textAlign,
                  maxLines: maxLines,
                  overflow: overflow,
                );
              },
            ),
    );
  }
}
