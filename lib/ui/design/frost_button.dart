// FrostButton: .circle / .pill / .primary (spec §4).
import 'package:flutter/widgets.dart';

import 'frost.dart';
import 'frost_pressable.dart';
import 'icons.dart';
import 'tokens.dart';

enum FrostButtonVariant { circle, pill, primary }

class FrostButton extends StatelessWidget {
  final FrostButtonVariant variant;
  final VoidCallback? onPressed;
  final FrostGlyph? icon;
  final String? label;
  final String? semanticLabel;
  final FrostTier tier;
  final FrostMode mode;
  final bool overVideo;
  final double? size;
  final bool expand;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Round icon button. [semanticLabel] names it for screen readers.
  const FrostButton.circle({
    super.key,
    required FrostGlyph this.icon,
    required this.onPressed,
    required String this.semanticLabel,
    this.tier = FrostTier.light,
    this.mode = FrostMode.live,
    this.overVideo = false,
    this.size = 48,
    this.focusNode,
    this.autofocus = false,
  }) : variant = FrostButtonVariant.circle,
       label = null,
       expand = false;

  /// Frosted capsule with a label and an optional leading icon.
  const FrostButton.pill({
    super.key,
    required String this.label,
    required this.onPressed,
    this.icon,
    this.tier = FrostTier.light,
    this.mode = FrostMode.live,
    this.overVideo = false,
    this.size = FrostSizes.minTouch,
    this.expand = false,
    this.focusNode,
    this.autofocus = false,
  }) : variant = FrostButtonVariant.pill,
       semanticLabel = null;

  /// The single white primary action of a screen.
  const FrostButton.primary({
    super.key,
    required String this.label,
    required this.onPressed,
    this.icon,
    this.size = FrostSizes.primaryHeight,
    this.expand = false,
    this.focusNode,
    this.autofocus = false,
  }) : variant = FrostButtonVariant.primary,
       semanticLabel = null,
       tier = FrostTier.heavy,
       mode = FrostMode.live,
       overVideo = false;

  @override
  Widget build(BuildContext context) {
    final height = size ?? FrostSizes.minTouch;
    final radius = FrostRadii.capsule(height);
    return FrostPressable(
      onTap: onPressed,
      radius: radius,
      focusNode: focusNode,
      autofocus: autofocus,
      semanticLabel: semanticLabel,
      builder: (context, state) {
        final Widget body = switch (variant) {
          FrostButtonVariant.circle => SizedBox.square(
            dimension: height,
            child: FrostSurface(
              tier: tier,
              radius: radius,
              mode: mode,
              overVideo: overVideo,
              child: Center(child: FrostIcon(icon!)),
            ),
          ),
          FrostButtonVariant.pill => SizedBox(
            height: height,
            width: expand ? double.infinity : null,
            child: FrostSurface(
              tier: tier,
              radius: radius,
              mode: mode,
              overVideo: overVideo,
              padding: const EdgeInsets.symmetric(horizontal: FrostSpacing.lg),
              child: _Label(icon: icon, label: label!),
            ),
          ),
          FrostButtonVariant.primary => SizedBox(
            height: height,
            width: expand ? double.infinity : null,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: FrostColors.primaryFill,
                borderRadius: BorderRadius.circular(radius),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: FrostSpacing.xl,
                ),
                child: IconTheme.merge(
                  data: const IconThemeData(color: FrostColors.onPrimary),
                  child: DefaultTextStyle.merge(
                    style: const TextStyle(color: FrostColors.onPrimary),
                    child: _Label(icon: icon, label: label!),
                  ),
                ),
              ),
            ),
          ),
        };
        return Opacity(opacity: state.enabled ? 1 : .38, child: body);
      },
    );
  }
}

class _Label extends StatelessWidget {
  final FrostGlyph? icon;
  final String label;
  const _Label({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      if (icon != null) ...[
        FrostIcon(icon!, size: 20),
        const SizedBox(width: FrostSpacing.xs),
      ],
      Flexible(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: FrostType.bodyLarge.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    ],
  );
}
