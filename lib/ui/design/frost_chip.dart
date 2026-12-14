// FrostChip: filter chips and metadata tags (spec §4).
//
// Selected chips are white with dark ink. Tags ("4K", "HDR10") are small,
// non-interactive and never sample the live backdrop.
import 'package:flutter/widgets.dart';

import 'frost.dart';
import 'frost_pressable.dart';
import 'icons.dart';
import 'motion.dart';
import 'tokens.dart';

class FrostChip extends StatelessWidget {
  final String label;
  final FrostGlyph? icon;
  final bool selected;
  final VoidCallback? onTap;
  final int? count;
  final FrostMode mode;
  final FocusNode? focusNode;
  final bool _tag;

  const FrostChip({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.selected = false,
    this.count,
    this.mode = FrostMode.ambient,
    this.focusNode,
  }) : _tag = false;

  /// A small static metadata label such as "4K" or "杜比视界".
  const FrostChip.tag({super.key, required this.label})
    : icon = null,
      selected = false,
      onTap = null,
      count = null,
      mode = FrostMode.ambient,
      focusNode = null,
      _tag = true;

  @override
  Widget build(BuildContext context) {
    if (_tag) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0x2EFFFFFF),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          child: Text(
            label,
            style: FrostType.micro.copyWith(
              color: FrostColors.textPrimary,
              fontSize: 11,
            ),
          ),
        ),
      );
    }
    const height = FrostSizes.chipHeight;
    final radius = FrostRadii.capsule(height);
    final ink = selected ? FrostColors.onPrimary : FrostColors.textPrimary;
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          FrostIcon(icon!, size: 18, color: ink),
          const SizedBox(width: 6),
        ],
        Text(
          label,
          maxLines: 1,
          style: FrostType.bodyLarge.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: ink,
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: 6),
          Text(
            '$count',
            style: FrostType.caption.copyWith(
              color: selected
                  ? FrostColors.onPrimary.withValues(alpha: .6)
                  : FrostColors.textTertiary,
            ),
          ),
        ],
      ],
    );
    return FrostPressable(
      onTap: onTap,
      radius: radius,
      selected: selected,
      focusNode: focusNode,
      builder: (context, state) => Opacity(
        opacity: state.enabled ? 1 : .38,
        child: SizedBox(
          height: height,
          child: AnimatedSwitcher(
            duration: FrostMotion.fade(context, FrostMotionKind.base),
            child: selected
                ? DecoratedBox(
                    key: const ValueKey(true),
                    decoration: BoxDecoration(
                      color: FrostColors.primaryFill,
                      borderRadius: BorderRadius.circular(radius),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Center(widthFactor: 1, child: content),
                    ),
                  )
                : FrostSurface(
                    key: const ValueKey(false),
                    tier: FrostTier.light,
                    radius: radius,
                    mode: mode,
                    shadow: false,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Center(widthFactor: 1, child: content),
                  ),
          ),
        ),
      ),
    );
  }
}
