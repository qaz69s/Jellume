import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../ui/tv_mode.dart';

/// Common playback rates as one segmented row. A single pill slides between
/// segments instead of each segment repainting its own background, so a rate
/// change animates without flicker. Rates outside the row fade the pill out.
class PlaybackSpeedSegments extends StatelessWidget {
  static const rates = [.5, .75, 1.0, 1.25, 1.5, 2.0];

  final double rate;
  final ValueChanged<double>? onSelected;

  const PlaybackSpeedSegments({
    super.key,
    required this.rate,
    required this.onSelected,
  });

  static String format(double rate) =>
      rate == rate.roundToDouble() ? rate.toStringAsFixed(1) : '$rate';

  @override
  Widget build(BuildContext context) {
    final index = rates.indexOf(rate);
    final motion = TvMode.reduceMotionOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      child: Semantics(
        label: context.tr('倍速'),
        container: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth / rates.length;
                return SizedBox(
                  height: 34,
                  child: Stack(
                    children: [
                      AnimatedPositioned(
                        duration: motion,
                        curve: Curves.easeOutCubic,
                        left: width * (index < 0 ? 2 : index),
                        top: 0,
                        bottom: 0,
                        width: width,
                        child: AnimatedOpacity(
                          duration: motion,
                          opacity: index < 0 ? 0 : 1,
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              color: Color(0xe6ffffff),
                              borderRadius: BorderRadius.all(
                                Radius.circular(9),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (final (i, value) in rates.indexed)
                            Expanded(
                              child: _Segment(
                                label: format(value),
                                selected: i == index,
                                motion: motion,
                                onTap: onSelected == null || i == index
                                    ? null
                                    : () => onSelected!(value),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final bool selected;
  final Duration motion;
  final VoidCallback? onTap;

  const _Segment({
    required this.label,
    required this.selected,
    required this.motion,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$label×',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap ?? () {},
        borderRadius: BorderRadius.circular(9),
        focusColor: Colors.white.withValues(alpha: .28),
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: motion,
            curve: Curves.easeOutCubic,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? const Color(0xff182336)
                  : Colors.white.withValues(alpha: .82),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            child: Text(label),
          ),
        ),
      ),
    );
  }
}
