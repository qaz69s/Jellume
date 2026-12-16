// Player transport row, timeline and rate chip in the frost language
// (spec §5.7): bare line glyphs inside the single over-video capsule, a
// heavy-tier primary play / pause key, and remote focus from FrostPressable
// (white 3 dp outline, scale 1.08, deeper shadow; spec §3.8).
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/models.dart' show clockTime;
import '../l10n/strings.dart';
import '../ui/design/frost.dart';
import '../ui/design/frost_pressable.dart';
import '../ui/design/icons.dart';
import '../ui/design/motion.dart';
import '../ui/design/tokens.dart';
import '../ui/tv_mode.dart';

/// Edge length of an ordinary transport key.
double playbackKeySize(BuildContext context) =>
    TvMode.isTelevision(context) ? 64 : 48;

/// Edge length of the heavy primary play / pause key.
double playbackPrimarySize(BuildContext context) =>
    TvMode.isTelevision(context) ? 70 : FrostSizes.primaryHeight;

/// One key of the player capsule. Draws no surface of its own unless it is
/// the [primary] key, so the capsule stays a single live blur layer.
class PlaybackControlButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final FrostGlyph? glyph;

  /// Custom content instead of [glyph], e.g. the seek arrow with seconds.
  final Widget? child;
  final FocusNode? focusNode;
  final bool primary;

  const PlaybackControlButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.glyph,
    this.child,
    this.focusNode,
    this.primary = false,
  }) : assert(glyph != null || child != null);

  @override
  Widget build(BuildContext context) {
    final tv = TvMode.isTelevision(context);
    final size = primary
        ? playbackPrimarySize(context)
        : playbackKeySize(context);
    final iconSize = tv ? 28.0 : FrostSizes.icon;
    final content = child ?? FrostIcon(glyph!, size: iconSize);
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: FrostPressable(
        onTap: onPressed,
        radius: size / 2,
        focusNode: focusNode,
        semanticLabel: label,
        builder: (context, state) {
          final Widget body = primary
              ? FrostSurface(
                  tier: FrostTier.heavy,
                  radius: size / 2,
                  overVideo: true,
                  // Nested in the capsule: tint only, never a second blur.
                  mode: FrostMode.tint,
                  shadow: false,
                  child: Center(child: content),
                )
              : Center(child: content);
          return Opacity(
            opacity: state.enabled ? 1 : .38,
            child: SizedBox.square(dimension: size, child: body),
          );
        },
      ),
    );
  }
}

class PlaybackTransportControls extends StatelessWidget {
  final bool playing, showSwitch;
  final int rewindSeconds, forwardSeconds;
  final VoidCallback? onPlayPause, onPrevious, onNext, onRewind, onForward;
  final FocusNode? playPauseFocusNode;
  final List<Widget> actions;
  final Widget? fullscreenButton;
  const PlaybackTransportControls({
    super.key,
    required this.playing,
    required this.showSwitch,
    required this.rewindSeconds,
    required this.forwardSeconds,
    this.onPlayPause,
    this.playPauseFocusNode,
    this.onPrevious,
    this.onNext,
    this.onRewind,
    this.onForward,
    this.actions = const [],
    this.fullscreenButton,
  });

  @override
  Widget build(BuildContext context) {
    final tv = TvMode.isTelevision(context);
    final diameter = playbackKeySize(context);
    final primary = playbackPrimarySize(context);
    final transport = [
      if (showSwitch)
        PlaybackControlButton(
          label: context.tr('上一个'),
          glyph: FrostGlyph.previous,
          onPressed: onPrevious,
        ),
      if (onRewind != null)
        _seekButton(context, rewindSeconds, forward: false, action: onRewind!),
      PlaybackControlButton(
        key: const ValueKey('player-play-pause'),
        label: playing ? context.tr('暂停') : context.tr('播放'),
        onPressed: onPlayPause,
        focusNode: playPauseFocusNode,
        primary: true,
        child: _PlayPauseIcon(playing: playing),
      ),
      if (onForward != null)
        _seekButton(context, forwardSeconds, forward: true, action: onForward!),
      if (showSwitch)
        PlaybackControlButton(
          label: context.tr('下一个'),
          glyph: FrostGlyph.next,
          onPressed: onNext,
        ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth ? constraints.maxWidth : 0.0;
        final fullscreen = fullscreenButton;
        final count =
            transport.length + actions.length + (fullscreen == null ? 0 : 1);
        final separation = !tv && count > transport.length ? 8.0 : 0.0;
        final spare =
            width - count * diameter - (primary - diameter) - separation;
        final gap = (spare / (count + 2)).clamp(0.0, tv ? 30.0 : 6.0);
        // Keep fullscreen reachable even when both seek and episode controls
        // are enabled. Only the remaining buttons scroll inside the capsule.
        final pinned = fullscreen != null && spare < 0 && width >= diameter * 2;
        final tools = [
          ...actions,
          if (fullscreen != null && !pinned) ...[
            if (!tv && actions.isNotEmpty) const _ToolDivider(),
            fullscreen,
          ],
        ];
        Widget group(List<Widget> buttons) => Row(
          mainAxisSize: MainAxisSize.min,
          spacing: gap,
          children: buttons,
        );

        final bar = SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: pinned ? width - diameter : width,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                group(transport),
                if (tools.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(left: separation),
                    child: group(tools),
                  ),
              ],
            ),
          ),
        );
        // The surrounding control surface supplies the frost, so the
        // timeline and the buttons share one capsule without a nested blur.
        if (!pinned) return bar;
        return Row(
          children: [
            Expanded(child: ClipRect(child: bar)),
            const _ToolDivider(),
            group([fullscreen]),
          ],
        );
      },
    );
  }

  Widget _seekButton(
    BuildContext context,
    int seconds, {
    required bool forward,
    required VoidCallback action,
  }) {
    final size = TvMode.isTelevision(context) ? 36.0 : 28.0;
    return PlaybackControlButton(
      label: context.tr(forward ? '快进 {0} 秒' : '快退 {0} 秒', [seconds]),
      onPressed: action,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            FrostIcon(
              forward ? FrostGlyph.forward : FrostGlyph.rewind,
              size: size,
            ),
            Padding(
              padding: EdgeInsets.only(top: size * .08),
              // The key's label already says the seconds.
              child: SizedBox.square(
                dimension: size * .4,
                child: ExcludeSemantics(
                  child: FittedBox(
                    child: Builder(
                      builder: (context) => Text(
                        '$seconds',
                        style: TextStyle(
                          color: IconTheme.of(context).color,
                          fontWeight: FontWeight.w700,
                          height: 1,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Time / progress / remaining. The full capsule row, or the mini progress
/// bar the capsule collapses into while the settings panel is open.
class PlaybackTimeline extends StatelessWidget {
  /// Milliseconds.
  final double position, duration, buffer;
  final ValueChanged<double>? onChanged, onChangeStart, onChangeEnd;

  /// Play / pause key that arrow-down returns to on TV.
  final FocusNode? playFocus;

  /// Read-only compact bar shown while a panel covers the capsule.
  final bool mini;

  const PlaybackTimeline({
    super.key,
    required this.position,
    required this.duration,
    required this.buffer,
    this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.playFocus,
    this.mini = false,
  });

  static Duration remaining(double duration, double position) {
    final left = Duration(milliseconds: (duration - position).round());
    return left.isNegative ? Duration.zero : left;
  }

  @override
  Widget build(BuildContext context) {
    final tv = TvMode.isTelevision(context);
    final known = duration > 0;
    final value = known ? position.clamp(0.0, duration) : 0.0;
    final left = remaining(duration, value);
    return LayoutBuilder(
      builder: (context, c) {
        Widget timestamp(Duration time, {String prefix = ''}) => ConstrainedBox(
          constraints: BoxConstraints(maxWidth: c.maxWidth * .25),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$prefix${clockTime(time)}',
              style: FrostType.caption.copyWith(
                color: FrostColors.textPrimary,
                fontSize: tv ? 19 : 13,
                fontWeight: FontWeight.w600,
                // The capsule supplies the soft shadow; the mini bar
                // floats on bare video and needs its own.
                shadows: mini ? const [FrostMaterial.videoTextShadow] : null,
              ),
            ),
          ),
        );
        Widget slider = Slider(
          value: value,
          max: known ? duration : 1,
          secondaryTrackValue: known ? buffer.clamp(0.0, duration) : 0,
          activeColor: FrostColors.textPrimary,
          secondaryActiveColor: FrostColors.textPrimary.withValues(alpha: .38),
          inactiveColor: FrostColors.textPrimary.withValues(alpha: .18),
          onChangeStart: onChangeStart,
          onChanged: known && !mini ? onChanged : null,
          onChangeEnd: onChangeEnd,
        );
        slider = SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: mini ? 3 : (tv ? 6 : 4),
            disabledActiveTrackColor: FrostColors.textPrimary,
            disabledSecondaryActiveTrackColor: FrostColors.textPrimary
                .withValues(alpha: .38),
            disabledInactiveTrackColor: FrostColors.textPrimary.withValues(
              alpha: .18,
            ),
            disabledThumbColor: FrostColors.textPrimary,
            thumbShape: RoundSliderThumbShape(
              enabledThumbRadius: tv ? 9 : 7,
              disabledThumbRadius: mini ? 5 : 7,
              elevation: 2,
            ),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
          ),
          child: playFocus == null || mini
              ? slider
              : playbackSliderNavigation(context, playFocus!, slider as Slider),
        );
        final row = Row(
          children: [
            timestamp(Duration(milliseconds: value.round())),
            Expanded(child: slider),
            Semantics(
              label: context.tr('剩余 {0}', [clockTime(left)]),
              excludeSemantics: true,
              child: timestamp(left, prefix: '-'),
            ),
          ],
        );
        return mini ? IgnorePointer(child: ExcludeFocus(child: row)) : row;
      },
    );
  }
}

// Horizontal seeking changes the traversal history. Return to the primary
// action explicitly so the slider's midpoint does not select a different icon.
Widget playbackSliderNavigation(
  BuildContext context,
  FocusNode play,
  Slider slider,
) {
  if (!TvMode.of(context)) return slider;
  return Focus(
    canRequestFocus: false,
    onKeyEvent: (_, event) {
      if (event.logicalKey != LogicalKeyboardKey.arrowDown ||
          play.parent == null ||
          !play.canRequestFocus) {
        return KeyEventResult.ignored;
      }
      if (event is KeyDownEvent) play.requestFocus();
      return KeyEventResult.handled;
    },
    child: Builder(
      builder: (context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Focus.of(context).hasFocus
              ? Border.all(
                  color: FrostFocus.outlineColor,
                  width: FrostFocus.outlineWidth,
                )
              : null,
        ),
        child: tvSliderNavigation(context, slider),
      ),
    ),
  );
}

class _ToolDivider extends StatelessWidget {
  const _ToolDivider();

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: SizedBox(
      width: 13,
      height: 22,
      child: Center(
        child: SizedBox(
          width: 1,
          height: 22,
          child: ColoredBox(color: Color(0x4DFFFFFF)),
        ),
      ),
    ),
  );
}

/// Cross-fades and scales between play and pause over motion.base so the
/// primary key never pops. Reduced motion keeps only the fade.
class _PlayPauseIcon extends StatelessWidget {
  final bool playing;
  const _PlayPauseIcon({required this.playing});

  @override
  Widget build(BuildContext context) {
    final size = TvMode.isTelevision(context) ? 30.0 : 24.0;
    final icon = FrostIcon(
      playing ? FrostGlyph.pause : FrostGlyph.play,
      key: ValueKey(playing),
      size: size,
    );
    final fade = FrostMotion.fade(context, FrostMotionKind.base);
    if (fade == Duration.zero) return icon;
    final reduced = FrostMotion.reduced(context);
    return AnimatedSwitcher(
      duration: fade,
      switchInCurve: FrostCurves.base,
      switchOutCurve: FrostCurves.base.flipped,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: reduced
            ? child
            : ScaleTransition(
                scale: Tween(begin: .72, end: 1.0).animate(animation),
                child: child,
              ),
      ),
      child: icon,
    );
  }
}

/// The current playback rate as a compact frost chip that opens the speed
/// menu.
class PlaybackRateChip extends StatelessWidget {
  final double rate;
  final VoidCallback? onPressed;
  const PlaybackRateChip({super.key, required this.rate, this.onPressed});

  static String label(double rate) {
    final text = rate == rate.roundToDouble()
        ? rate.toStringAsFixed(1)
        : rate.toString();
    return '$text×';
  }

  @override
  Widget build(BuildContext context) {
    final tv = TvMode.isTelevision(context);
    final text = label(rate);
    final height = tv ? 44.0 : FrostSizes.chipHeight;
    final radius = FrostRadii.capsule(height);
    // Keep a 48 dp touch target around the 36 dp chip.
    return Tooltip(
      message: context.tr('倍速'),
      excludeFromSemantics: true,
      child: FrostPressable(
        onTap: onPressed,
        radius: radius,
        semanticLabel: '${context.tr('倍速')} $text',
        builder: (context, state) => Opacity(
          opacity: state.enabled ? 1 : .38,
          child: SizedBox(
            height: playbackKeySize(context),
            child: Center(
              child: SizedBox(
                height: height,
                child: FrostSurface(
                  tier: FrostTier.light,
                  radius: radius,
                  overVideo: true,
                  mode: FrostMode.tint,
                  shadow: false,
                  padding: EdgeInsets.symmetric(horizontal: tv ? 18 : 14),
                  child: Center(
                    widthFactor: 1,
                    child: AnimatedSwitcher(
                      duration: FrostMotion.fade(context, FrostMotionKind.base),
                      child: Text(
                        text,
                        key: ValueKey(text),
                        style: FrostType.bodyLarge.copyWith(
                          fontSize: tv ? 19 : 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
