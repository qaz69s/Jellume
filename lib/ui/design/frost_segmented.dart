// FrostSegmented: seasons, library kinds, playback speed (spec §4).
//
// A Frost 1 track with a white thumb that slides over motion.base. Each
// segment is focusable; left / right on a remote move between segments.
import 'package:flutter/widgets.dart';

import 'frost.dart';
import 'frost_pressable.dart';
import 'motion.dart';
import 'tokens.dart';

class FrostSegment<T> {
  final T value;
  final String label;
  const FrostSegment({required this.value, required this.label});
}

class FrostSegmented<T> extends StatelessWidget {
  final List<FrostSegment<T>> segments;
  final T selected;
  final ValueChanged<T>? onChanged;
  final FrostMode mode;
  final double height;

  const FrostSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.mode = FrostMode.ambient,
    this.height = 40,
  }) : assert(segments.length > 0);

  @override
  Widget build(BuildContext context) {
    const inset = 4.0;
    final radius = FrostRadii.capsule(height);
    final index = segments
        .indexWhere((s) => s.value == selected)
        .clamp(0, segments.length - 1);
    final enabled = onChanged != null;
    return Opacity(
      opacity: enabled ? 1 : .38,
      child: SizedBox(
        height: height,
        child: FrostSurface(
          tier: FrostTier.light,
          radius: radius,
          mode: mode,
          shadow: false,
          padding: const EdgeInsets.all(inset),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth / segments.length;
              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: FrostMotion.movement(
                      context,
                      FrostMotionKind.base,
                    ),
                    curve: FrostCurves.base,
                    left: width * index,
                    width: width,
                    top: 0,
                    bottom: 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: FrostColors.primaryFill,
                        borderRadius: BorderRadius.circular(radius - inset),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < segments.length; i++)
                        Expanded(
                          child: FrostPressable(
                            onTap: enabled
                                ? () => onChanged!(segments[i].value)
                                : null,
                            radius: radius - inset,
                            selected: i == index,
                            focusScale: false,
                            insetFocus: true,
                            builder: (context, _) => Center(
                              child: AnimatedDefaultTextStyle(
                                duration: FrostMotion.fade(
                                  context,
                                  FrostMotionKind.base,
                                ),
                                style: FrostType.bodyLarge.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: i == index
                                      ? FrostColors.onPrimary
                                      : FrostColors.textSecondary,
                                ),
                                child: Text(
                                  segments[i].label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
