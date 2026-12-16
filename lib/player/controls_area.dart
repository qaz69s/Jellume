import 'dart:math' as math;
import 'dart:ui' show DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/design/frost.dart';
import '../ui/design/motion.dart';
import '../ui/design/tokens.dart';
import '../ui/theme.dart' show glassForeground;
import '../ui/tv_mode.dart';

/// Keeps the transport panel in one pane while the video uses the entire view.
class PlaybackControlsArea extends StatelessWidget {
  const PlaybackControlsArea({
    super.key,
    required this.child,
    this.hidden = false,
    this.avoidAndroidFold = false,
  });

  final Widget child;
  final bool hidden;
  final bool avoidAndroidFold;

  @override
  Widget build(BuildContext context) {
    // Keep transport focus nodes attached while a timing dialog covers the menu.
    final content = Offstage(offstage: hidden, child: child);
    final foldInsets = _foldInsets(context);
    if (foldInsets != EdgeInsets.zero ||
        TvMode.isTelevision(context) ||
        MediaQuery.orientationOf(context) != Orientation.landscape) {
      return SafeArea(minimum: foldInsets, child: content);
    }

    final padding = MediaQuery.paddingOf(context);
    return SafeArea(
      minimum: EdgeInsets.symmetric(
        horizontal: math.max(padding.left, padding.right),
      ),
      child: content,
    );
  }

  EdgeInsets _foldInsets(BuildContext context) {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.iOS &&
            !(avoidAndroidFold &&
                defaultTargetPlatform == TargetPlatform.android)) ||
        TvMode.isTelevision(context)) {
      return EdgeInsets.zero;
    }

    // On iOS, the Duo adapter supplies fold geometry through MediaQuery.
    final folds = MediaQuery.displayFeaturesOf(context)
        .where(
          (feature) =>
              (feature.type == DisplayFeatureType.fold ||
                  feature.type == DisplayFeatureType.hinge) &&
              feature.state == DisplayFeatureState.postureHalfOpened,
        )
        .map((feature) => feature.bounds);
    if (folds.isEmpty) return EdgeInsets.zero;

    final window = Offset.zero & MediaQuery.sizeOf(context);
    final safeBounds = MediaQuery.paddingOf(context).deflateRect(window);
    Rect? pane;
    for (final screen in DisplayFeatureSubScreen.subScreensInBounds(
      window,
      folds,
    )) {
      final usable = screen.intersect(safeBounds);
      if (usable.isEmpty) continue;
      // Prefer the lower pane in tabletop posture and the wider safe pane
      // in book posture. Both the safe area and the fold use window coordinates.
      if (pane == null ||
          usable.bottom > pane.bottom ||
          (usable.bottom == pane.bottom && usable.width > pane.width)) {
        pane = usable;
      }
    }
    if (pane == null || pane == safeBounds) return EdgeInsets.zero;

    return EdgeInsets.fromLTRB(
      pane.left,
      pane.top,
      window.right - pane.right,
      window.bottom - pane.bottom,
    );
  }
}

/// The render tier for glass over this video (spec §6.2, §9).
///
/// Backdrop filters can only sample video drawn into Flutter's own layer
/// tree (a Texture). When the video sits in a separate platform surface
/// (SurfaceView on Android, a native view on Apple TV) the shader path has
/// nothing to refract, so the high tier drops to standard: live blur and
/// grain without the shader. media_kit renders Android video through a
/// Texture, which this keeps.
FrostRenderTier playbackRenderTier(
  FrostRenderTier base, {
  required bool surfaceView,
}) => surfaceView && base == FrostRenderTier.high
    ? FrostRenderTier.standard
    : base;

/// Applies [playbackRenderTier] below the startup scope.
class PlaybackRenderScope extends StatelessWidget {
  final bool surfaceView;
  final Widget child;
  const PlaybackRenderScope({
    super.key,
    required this.surfaceView,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final base = FrostRenderScope.of(context);
    final tier = playbackRenderTier(base, surfaceView: surfaceView);
    if (tier == base) return child;
    return FrostRenderScope(tier: tier, child: child);
  }
}

/// Shows and hides player controls by opacity and a translation of at most
/// 12 dp only (spec §3.7). The child stays laid out while hidden, so a
/// toggle never triggers layout; hidden controls take no taps, focus or
/// semantics.
class PlaybackControlsMotion extends StatelessWidget {
  const PlaybackControlsMotion({
    super.key,
    required this.visible,
    required this.child,
    this.top = false,
  });

  final bool visible, top;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final fade = FrostMotion.fade(context, FrostMotionKind.base);
    final move = FrostMotion.movement(context, FrostMotionKind.base);
    final distance = FrostPress.maxControlOffset * (top ? -1 : 1);
    return IgnorePointer(
      ignoring: !visible,
      child: ExcludeFocus(
        excluding: !visible,
        child: ExcludeSemantics(
          excluding: !visible,
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: fade,
            curve: FrostCurves.base,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: visible ? 0 : distance),
              duration: move,
              curve: FrostCurves.base,
              child: child,
              builder: (_, dy, content) =>
                  Transform.translate(offset: Offset(0, dy), child: content),
            ),
          ),
        ),
      ),
    );
  }
}

class PlaybackBottomControls extends StatelessWidget {
  const PlaybackBottomControls({
    super.key,
    required this.padding,
    required this.skip,
    required this.visible,
    required this.child,
    this.mini,
    this.miniVisible = false,
    this.miniEndInset = 0,
  });
  final EdgeInsets padding;
  final Widget? skip;
  final bool visible;
  final Widget child;

  /// Mini progress bar the capsule collapses into while a panel is open.
  final Widget? mini;
  final bool miniVisible;

  /// Room left for a side panel at the end edge.
  final double miniEndInset;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // The skip key floats above the capsule's top-right corner and
          // keeps its place whether the capsule is shown or not.
          if (skip != null) Flexible(child: skip!),
          Stack(
            alignment: Alignment.bottomCenter,
            children: [
              PlaybackControlsMotion(
                key: const ValueKey('transport-motion'),
                visible: visible && !miniVisible,
                child: child,
              ),
              if (mini case final bar?)
                Positioned(
                  left: 0,
                  right: miniEndInset,
                  bottom: 0,
                  child: PlaybackControlsMotion(
                    key: const ValueKey('mini-progress-motion'),
                    visible: miniVisible,
                    child: bar,
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// The single over-video frost capsule holding the timeline and every key.
class PlaybackControlSurface extends StatelessWidget {
  const PlaybackControlSurface({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tv = TvMode.of(context);
    // FrostSurface is its own repaint boundary, so per-frame progress
    // repaints never invalidate the video or the top bar.
    return FrostSurface(
      key: const ValueKey('player-control-capsule'),
      tier: FrostTier.light,
      radius: FrostRadii.dialog,
      overVideo: true,
      padding: tv
          ? const EdgeInsets.fromLTRB(28, 12, 28, 14)
          : const EdgeInsets.fromLTRB(16, 6, 12, 6),
      child: glassForeground(context, true, child),
    );
  }
}

/// A frost panel over the video (next-episode card, subtitle timing, held
/// rate): over-video frost with white ink and the soft text shadow.
class PlaybackPanelFrost extends StatelessWidget {
  const PlaybackPanelFrost({
    super.key,
    required this.child,
    this.radius = FrostRadii.card,
    this.padding = EdgeInsets.zero,
    this.tier = FrostTier.medium,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final FrostTier tier;

  @override
  Widget build(BuildContext context) {
    Widget content = glassForeground(context, true, child);
    if (!TvMode.of(context)) {
      final ink = FrostSurface.foregroundOf(context, tier, overVideo: true);
      content = IconButtonTheme(
        data: IconButtonThemeData(
          style: IconButton.styleFrom(
            foregroundColor: ink,
            disabledForegroundColor: ink.withValues(alpha: .38),
          ),
        ),
        child: content,
      );
    }
    return FrostSurface(
      tier: tier,
      radius: radius,
      overVideo: true,
      padding: padding,
      child: content,
    );
  }
}
