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
    this.style,
    this.duration = const Duration(milliseconds: 450),
    this.curve = Curves.easeOutCubic,
    this.animateOnMount = false,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final int amountMinor;
  final AppCurrency currency;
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

    return TweenAnimationBuilder<int>(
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
    );
  }
}
