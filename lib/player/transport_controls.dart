import 'package:flutter/services.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../ui/tv_mode.dart';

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
    final diameter = tv ? 64.0 : 48.0;
    final transport = [
      if (showSwitch)
        IconButton(
          tooltip: context.tr('上一个'),
          onPressed: onPrevious,
          icon: const Icon(CupertinoIcons.backward_end_fill),
        ),
      if (onRewind != null)
        _seekButton(context, rewindSeconds, forward: false, action: onRewind!),
      IconButton(
        tooltip: playing ? context.tr('暂停') : context.tr('播放'),
        onPressed: onPlayPause,
        focusNode: playPauseFocusNode,
        icon: _PlayPauseIcon(playing: playing),
        style: _buttonStyle(context, primary: true),
      ),
      if (onForward != null)
        _seekButton(context, forwardSeconds, forward: true, action: onForward!),
      if (showSwitch)
        IconButton(
          tooltip: context.tr('下一个'),
          onPressed: onNext,
          icon: const Icon(CupertinoIcons.forward_end_fill),
        ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth ? constraints.maxWidth : 0.0;
        final fullscreen = fullscreenButton;
        final count =
            transport.length + actions.length + (fullscreen == null ? 0 : 1);
        final separation = !tv && count > transport.length ? 8.0 : 0.0;
        final spare = width - count * diameter - separation;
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
        Widget group(List<Widget> buttons) {
          return IconButtonTheme(
            data: IconButtonThemeData(style: _buttonStyle(context)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: gap,
              children: buttons,
            ),
          );
        }

        final bar = SingleChildScrollView(
          scrollDirection: Axis.horizontal,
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
        // The surrounding control surface supplies the glass, so the
        // timeline and the buttons share one capsule without a nested blur.
        if (!pinned) return bar;
        return Row(
          children: [
            Expanded(child: bar),
            const _ToolDivider(),
            group([fullscreen]),
          ],
        );
      },
    );
  }

  ButtonStyle _buttonStyle(BuildContext context, {bool primary = false}) {
    final tv = TvMode.isTelevision(context);
    final flat =
        TvMode.usesLightweightRendering(context) ||
        MediaQuery.highContrastOf(context);
    const ink = Color(0xff182336);
    return ButtonStyle(
      fixedSize: WidgetStatePropertyAll(Size.square(tv ? 64 : 48)),
      padding: const WidgetStatePropertyAll(EdgeInsets.zero),
      iconSize: WidgetStatePropertyAll(tv ? 28 : 22),
      animationDuration: tv ? Duration.zero : null,
      elevation: const WidgetStatePropertyAll(0),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? Colors.white38
            : states.contains(WidgetState.focused)
            ? ink
            : Colors.white,
      ),
      backgroundBuilder: (context, states, child) {
        final focus = states.contains(WidgetState.focused);
        if (!focus && !primary) return child!;
        return Container(
          margin: const EdgeInsets.all(2),
          padding: focus ? const EdgeInsets.all(3) : EdgeInsets.zero,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: focus ? ink : null,
            border: focus ? Border.all(color: Colors.white, width: 2) : null,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: focus
                  ? Colors.white
                  : flat
                  ? const Color(0xff394e66)
                  : null,
              gradient: focus || flat
                  ? null
                  : const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0x77ffffff),
                        Color(0x20162232),
                        Color(0x45ffffff),
                      ],
                      stops: [0, .54, 1],
                    ),
              border: focus ? null : Border.all(color: Colors.white54),
            ),
            child: child,
          ),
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
    final size = TvMode.isTelevision(context) ? 36.0 : 30.0;
    return IconButton(
      tooltip: context.tr(forward ? '快进 {0} 秒' : '快退 {0} 秒', [seconds]),
      onPressed: action,
      icon: ExcludeSemantics(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.flip(
              flipX: forward,
              child: Icon(Icons.replay_rounded, size: size),
            ),
            Padding(
              padding: EdgeInsets.only(top: size * .14),
              child: SizedBox.square(
                dimension: size * .46,
                child: FittedBox(
                  child: Builder(
                    builder: (context) => Text(
                      '$seconds',
                      style: TextStyle(
                        color: IconTheme.of(context).color,
                        fontWeight: FontWeight.bold,
                        height: 1,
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
              ? Border.all(color: Colors.white, width: 2)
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
          child: ColoredBox(color: Color(0x4dffffff)),
        ),
      ),
    ),
  );
}

/// Cross-fades and scales between play and pause so the primary button never
/// pops. Reduced motion swaps the glyph immediately.
class _PlayPauseIcon extends StatelessWidget {
  final bool playing;
  const _PlayPauseIcon({required this.playing});

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      playing ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
      key: ValueKey(playing),
    );
    if (TvMode.reduceMotionOf(context) ||
        TvMode.usesLightweightRendering(context)) {
      return icon;
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 160),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: .72, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      child: icon,
    );
  }
}

/// The current playback rate as a compact pill that opens the speed menu.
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
    return Tooltip(
      message: context.tr('倍速'),
      child: TextButton(
        onPressed: onPressed,
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size(tv ? 64 : 52, tv ? 40 : 30)),
          fixedSize: WidgetStatePropertyAll(Size.fromHeight(tv ? 40 : 30)),
          padding: WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: tv ? 16 : 11),
          ),
          tapTargetSize: MaterialTapTargetSize.padded,
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.focused)
                ? const Color(0xff182336)
                : Colors.white,
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.focused) ? Colors.white : null,
          ),
          side: const WidgetStatePropertyAll(
            BorderSide(color: Color(0x80ffffff)),
          ),
          textStyle: WidgetStatePropertyAll(
            TextStyle(
              fontSize: tv ? 17 : 13,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        child: Semantics(
          label: '${context.tr('倍速')} $text',
          excludeSemantics: true,
          child: AnimatedSwitcher(
            duration: TvMode.reduceMotionOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 160),
            child: Text(text, key: ValueKey(text)),
          ),
        ),
      ),
    );
  }
}
