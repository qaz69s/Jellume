// Unified motion for the frost design language (spec §3.7).
//
// Same kind of action, same curve, same duration. When the system asks to
// reduce motion, movement durations collapse to zero while fades are kept.
// On TV lightweight rendering shared elements and blur fades are dropped.
import 'package:flutter/widgets.dart';

import '../tv_mode.dart';
import 'tokens.dart';

enum FrostMotionKind { fast, base, slow, ambient, page }

abstract final class FrostMotion {
  static bool reduced(BuildContext context) => TvMode.reduceMotionOf(context);

  static bool lightweight(BuildContext context) =>
      TvMode.usesLightweightRendering(context);

  static Duration _raw(FrostMotionKind kind) => switch (kind) {
    FrostMotionKind.fast => FrostDurations.fast,
    FrostMotionKind.base => FrostDurations.base,
    FrostMotionKind.slow => FrostDurations.slow,
    FrostMotionKind.ambient => FrostDurations.ambient,
    FrostMotionKind.page => FrostDurations.page,
  };

  static Curve curve(FrostMotionKind kind) => switch (kind) {
    FrostMotionKind.fast => FrostCurves.fast,
    FrostMotionKind.base => FrostCurves.base,
    FrostMotionKind.slow => FrostCurves.slow,
    FrostMotionKind.ambient => FrostCurves.ambient,
    FrostMotionKind.page => FrostCurves.base,
  };

  /// Duration for movement (scale, slide, size). Zero when motion is reduced.
  static Duration movement(BuildContext context, FrostMotionKind kind) =>
      reduced(context) || lightweight(context) ? Duration.zero : _raw(kind);

  /// Duration for a cross-fade. Kept under reduced motion (spec: "保留淡入淡出"),
  /// dropped on TV lightweight rendering ("直接切换").
  static Duration fade(BuildContext context, FrostMotionKind kind) =>
      lightweight(context) ? Duration.zero : _raw(kind);
}

/// Fade-through page transition used for poster -> detail (motion.page).
///
/// Shared elements are supplied by the caller with [Hero]; on TV lightweight
/// rendering the route switches without animation.
class FrostPageRoute<T> extends PageRouteBuilder<T> {
  FrostPageRoute({required WidgetBuilder builder, super.settings})
    : super(
        transitionDuration: FrostDurations.page,
        reverseTransitionDuration: FrostDurations.page,
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: _transition,
      );

  static Widget _transition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondary,
    Widget child,
  ) {
    if (FrostMotion.lightweight(context)) return child;
    final reduced = FrostMotion.reduced(context);
    // Fade-through: the incoming page fades in during the second half while
    // the outgoing page fades out during the first half.
    final incoming = CurvedAnimation(
      parent: animation,
      curve: const Interval(.35, 1, curve: Curves.easeOut),
    );
    final outgoing = CurvedAnimation(
      parent: secondary,
      curve: const Interval(0, .35, curve: Curves.easeIn),
    );
    Widget result = FadeTransition(opacity: incoming, child: child);
    if (!reduced) {
      result = ScaleTransition(
        scale: Tween(begin: .96, end: 1.0).animate(incoming),
        child: result,
      );
    }
    return FadeTransition(
      opacity: Tween(begin: 1.0, end: 0.0).animate(outgoing),
      child: result,
    );
  }
}

/// Shows and hides controls by changing opacity and translation only
/// (≤ 12 dp), never size, so toggling never triggers layout.
class FrostReveal extends StatelessWidget {
  final bool visible;
  final Widget child;

  /// Direction the child slides from when hidden, in multiples of 12 dp.
  final Offset from;

  const FrostReveal({
    super.key,
    required this.visible,
    required this.child,
    this.from = const Offset(0, 1),
  });

  @override
  Widget build(BuildContext context) {
    final fade = FrostMotion.fade(context, FrostMotionKind.slow);
    final move = FrostMotion.movement(context, FrostMotionKind.slow);
    final offset = visible ? Offset.zero : from * FrostPress.maxControlOffset;
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: fade,
        curve: FrostCurves.slow,
        child: TweenAnimationBuilder<Offset>(
          tween: Tween(end: offset),
          duration: move,
          curve: FrostCurves.slow,
          child: child,
          builder: (_, value, child) =>
              Transform.translate(offset: value, child: child),
        ),
      ),
    );
  }
}
