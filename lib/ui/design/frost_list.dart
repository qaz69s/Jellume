// FrostListGroup / FrostListItem: settings groups (spec §4).
//
// Icon square + title + value / switch / chevron, 1 dp separators inside a
// group. Groups scroll, so they use static frost by default.
import 'package:flutter/widgets.dart';

import 'frost.dart';
import 'frost_pressable.dart';
import 'icons.dart';
import 'motion.dart';
import 'tokens.dart';

class FrostListGroup extends StatelessWidget {
  final String? header;
  final String? footer;
  final List<Widget> children;
  final FrostMode mode;

  /// Draws the group on its own frost surface. Pass false inside a panel
  /// that is already frost (the player settings panel), where rows sit
  /// directly on the panel without separators.
  final bool surface;

  const FrostListGroup({
    super.key,
    this.header,
    this.footer,
    required this.children,
    this.mode = FrostMode.ambient,
    this.surface = true,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (header != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            FrostSpacing.xxs,
            0,
            FrostSpacing.xxs,
            FrostSpacing.xs,
          ),
          child: Semantics(
            header: true,
            child: Text(
              header!,
              style: FrostType.caption.copyWith(
                color: FrostColors.textTertiary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      if (!surface)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        )
      else
        FrostSurface(
          tier: FrostTier.light,
          radius: FrostRadii.card,
          mode: mode,
          shadow: false,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  const Padding(
                    padding: EdgeInsets.only(left: 58),
                    child: SizedBox(
                      height: 1,
                      width: double.infinity,
                      child: ColoredBox(color: FrostColors.divider),
                    ),
                  ),
                children[i],
              ],
            ],
          ),
        ),
      if (footer != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            FrostSpacing.xxs,
            FrostSpacing.xs,
            FrostSpacing.xxs,
            0,
          ),
          child: Text(
            footer!,
            style: FrostType.caption.copyWith(color: FrostColors.textTertiary),
          ),
        ),
    ],
  );
}

class FrostListItem extends StatelessWidget {
  final FrostGlyph? icon;
  final Color iconBackground;
  final String title;
  final String? subtitle;
  final String? value;

  /// Shows a switch when non-null.
  final bool? toggled;
  final ValueChanged<bool>? onToggle;
  final VoidCallback? onTap;

  /// Shows a chevron (navigates to a sub page). Defaults to `onTap != null`.
  final bool? chevron;
  final FocusNode? focusNode;

  const FrostListItem({
    super.key,
    required this.title,
    this.icon,
    this.iconBackground = const Color(0xFF3A6EA5),
    this.subtitle,
    this.value,
    this.onTap,
    this.chevron,
    this.focusNode,
  }) : toggled = null,
       onToggle = null;

  const FrostListItem.toggle({
    super.key,
    required this.title,
    required bool this.toggled,
    required this.onToggle,
    this.icon,
    this.iconBackground = const Color(0xFF3A6EA5),
    this.subtitle,
    this.focusNode,
  }) : value = null,
       onTap = null,
       chevron = false;

  @override
  Widget build(BuildContext context) {
    final isToggle = toggled != null;
    final tap = isToggle
        ? (onToggle == null ? null : () => onToggle!(!toggled!))
        : onTap;
    return FrostPressable(
      onTap: tap,
      radius: FrostRadii.card,
      focusScale: false,
      insetFocus: true,
      focusNode: focusNode,
      selected: toggled,
      builder: (context, state) => Opacity(
        opacity: state.enabled || isToggle ? 1 : .38,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: FrostSpacing.md,
              vertical: FrostSpacing.xs,
            ),
            child: Row(
              children: [
                if (icon != null && iconBackground.a == 0) ...[
                  // Plain line icon, as on the player settings panel.
                  FrostIcon(icon!, color: FrostColors.textPrimary),
                  const SizedBox(width: FrostSpacing.md),
                ] else if (icon != null) ...[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: iconBackground,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SizedBox.square(
                      dimension: 30,
                      child: Center(
                        child: FrostIcon(
                          icon!,
                          size: 18,
                          color: FrostColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: FrostSpacing.sm),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: FrostType.bodyLarge.copyWith(
                          color: FrostColors.textPrimary,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: FrostType.caption.copyWith(
                            color: FrostColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                if (value != null) ...[
                  const SizedBox(width: FrostSpacing.xs),
                  // Long values (audio track titles) ellipsize instead of
                  // pushing the chevron out of the row.
                  Flexible(
                    child: Text(
                      value!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: FrostType.bodyLarge.copyWith(
                        color: FrostColors.textSecondary,
                      ),
                    ),
                  ),
                ],
                if (isToggle) ...[
                  const SizedBox(width: FrostSpacing.xs),
                  FrostSwitch(value: toggled!, enabled: onToggle != null),
                ] else if (chevron ?? onTap != null) ...[
                  const SizedBox(width: FrostSpacing.xxs),
                  const FrostIcon(
                    FrostGlyph.chevronRight,
                    size: 18,
                    color: FrostColors.textTertiary,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Visual switch; the surrounding row handles taps and focus.
class FrostSwitch extends StatelessWidget {
  final bool value;
  final bool enabled;
  const FrostSwitch({super.key, required this.value, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    final duration = FrostMotion.movement(context, FrostMotionKind.fast);
    return Opacity(
      opacity: enabled ? 1 : .38,
      child: AnimatedContainer(
        duration: FrostMotion.fade(context, FrostMotionKind.fast),
        curve: FrostCurves.fast,
        width: 50,
        height: 30,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: value ? FrostColors.toggleOn : const Color(0x33FFFFFF),
          borderRadius: BorderRadius.circular(15),
        ),
        child: AnimatedAlign(
          duration: duration,
          curve: FrostCurves.fast,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              color: FrostColors.primaryFill,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: SizedBox.square(dimension: 26),
          ),
        ),
      ),
    );
  }
}
