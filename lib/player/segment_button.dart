import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/skip_segments.dart';
import '../l10n/strings.dart';
import '../ui/design/frost.dart';
import '../ui/design/frost_pressable.dart';
import '../ui/design/icons.dart';
import '../ui/design/motion.dart';
import '../ui/design/tokens.dart';
import '../ui/tv_mode.dart';

class SegmentButton extends StatefulWidget {
  const SegmentButton({
    super.key,
    required this.progress,
    required this.position,
    required this.segments,
    required this.seek,
    required this.focusNode,
    required this.restoreFocus,
  });

  final Listenable progress;
  final int Function() position;
  final List<SkipSegment> segments;
  final Future<void> Function(Duration) seek;
  final FocusNode focusNode;
  final VoidCallback restoreFocus;

  @override
  State<SegmentButton> createState() => _SegmentButtonState();
}

class _SegmentButtonState extends State<SegmentButton> {
  SkipSegment? active;
  SkipSegment? dismissed;
  bool _reachedEnd = false;

  SkipSegment? current(int position) {
    return widget.segments
        .where((s) => position >= s.start && position < s.end)
        .firstOrNull;
  }

  @override
  void initState() {
    super.initState();
    widget.progress.addListener(update);
    active = current(widget.position());
  }

  @override
  void didUpdateWidget(SegmentButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress) {
      oldWidget.progress.removeListener(update);
      widget.progress.addListener(update);
      dismissed = null;
    }
    update();
  }

  void update() {
    final position = widget.position();
    final next = current(position);
    final skipped = dismissed;
    if (skipped != null) {
      // A seek may report the exact end, then settle a few milliseconds
      // earlier. Keep the dismissal across that boundary, not across replays.
      if ((next == null || next == skipped) && _nearEnd(skipped, position)) {
        _reachedEnd = true;
      } else if (_reachedEnd || next != skipped) {
        dismissed = null;
      }
    }
    if (active == next && dismissed == skipped) return;
    if (next == null && widget.focusNode.hasFocus) widget.restoreFocus();
    setState(() => active = next);
  }

  bool _nearEnd(SkipSegment segment, int position) {
    final tolerance = ((segment.end - segment.start) ~/ 100).clamp(0, 5);
    return (position - segment.end).abs() <= tolerance;
  }

  @override
  void dispose() {
    widget.progress.removeListener(update);
    super.dispose();
  }

  Future<void> skip(SkipSegment segment) async {
    final position = widget.position();
    if (current(position) != segment || dismissed != null) return;
    if (widget.focusNode.hasFocus) widget.restoreFocus();
    _reachedEnd = _nearEnd(segment, position);
    setState(() => dismissed = segment);
    try {
      await widget.seek(Duration(milliseconds: segment.end));
    } catch (_) {
      if (mounted) setState(() => dismissed = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final segment = active;
    if (segment == null || dismissed != null) return const SizedBox.shrink();
    final tv = TvMode.isTelevision(context);
    final height = tv ? 64.0 : FrostSizes.primaryMinHeight;
    final radius = FrostRadii.capsule(height);
    final label = context.tr(
      segment.kind == SegmentKind.intro ? '跳过片头' : '跳过片尾',
    );
    // Floats above the capsule's top-right corner (spec §5.7).
    final button = Padding(
      padding: const EdgeInsets.only(bottom: FrostSpacing.sm),
      child: FrostPressable(
        key: const ValueKey('player-skip-segment'),
        onTap: () => unawaited(skip(segment)),
        radius: radius,
        focusNode: widget.focusNode,
        semanticLabel: label,
        builder: (context, _) => SizedBox(
          height: height,
          child: FrostSurface(
            tier: FrostTier.light,
            radius: radius,
            overVideo: true,
            padding: const EdgeInsets.symmetric(horizontal: FrostSpacing.lg),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FrostType.bodyLarge.copyWith(
                      fontSize: tv ? 22 : 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: FrostSpacing.xs),
                FrostIcon(FrostGlyph.next, size: tv ? 24 : 18),
              ],
            ),
          ),
        ),
      ),
    );
    final fade = FrostMotion.fade(context, FrostMotionKind.base);
    if (fade == Duration.zero) return button;
    final move =
        FrostMotion.movement(context, FrostMotionKind.base) > Duration.zero
        ? FrostPress.maxControlOffset
        : 0.0;
    // Ease the pill in when a segment starts instead of popping into view.
    return TweenAnimationBuilder<double>(
      key: ValueKey(segment),
      tween: Tween(begin: 0, end: 1),
      duration: fade,
      curve: FrostCurves.base,
      child: button,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(move * (1 - value), 0),
          child: child,
        ),
      ),
    );
  }
}
