// Shared press and focus behaviour for every interactive frost component.
//
// Press: scale 0.96 over motion.fast. Focus (TV remote, keyboard): white
// 3 dp outer outline, scale 1.08 and a deeper shadow over 220 ms (spec §3.8).
// Select / Enter / Space activate through ActivateIntent, so Android TV and
// Apple TV remotes work without extra wiring.
import 'package:flutter/widgets.dart';

import 'frost.dart' show OuterShadowPainter;
import 'motion.dart';
import 'tokens.dart';

class FrostInteraction {
  final bool pressed, focused, enabled;
  const FrostInteraction({
    this.pressed = false,
    this.focused = false,
    this.enabled = true,
  });
}

typedef FrostInteractionBuilder = Widget Function(
  BuildContext context,
  FrostInteraction state,
);

class FrostPressable extends StatefulWidget {
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Corner radius of the focus outline.
  final double radius;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? semanticLabel;
  final bool? selected;
  final bool focusScale;

  /// Draws the focus outline inside the bounds, for rows inside a clipped
  /// group (list items, segments).
  final bool insetFocus;
  final FrostInteractionBuilder builder;

  /// Optional key handler, e.g. a segmented control moving its selection.
  final KeyEventResult Function(FocusNode, KeyEvent)? onKeyEvent;
  final ValueChanged<bool>? onFocusChange;

  const FrostPressable({
    super.key,
    required this.onTap,
    required this.radius,
    required this.builder,
    this.onLongPress,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.selected,
    this.focusScale = true,
    this.insetFocus = false,
    this.onKeyEvent,
    this.onFocusChange,
  });

  @override
  State<FrostPressable> createState() => _FrostPressableState();
}

class _FrostPressableState extends State<FrostPressable> {
  bool _pressed = false, _focused = false;

  bool get _enabled => widget.onTap != null || widget.onLongPress != null;

  late final _actions = <Type, Action<Intent>>{
    ActivateIntent: CallbackAction<ActivateIntent>(
      onInvoke: (_) {
        widget.onTap?.call();
        return null;
      },
    ),
  };

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  void didUpdateWidget(FrostPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled && (_pressed || _focused)) {
      _pressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _enabled;
    final state = FrostInteraction(
      pressed: _pressed && enabled,
      focused: _focused && enabled,
      enabled: enabled,
    );
    final scale = state.pressed
        ? FrostPress.scale
        : state.focused && widget.focusScale
        ? FrostFocus.scale
        : 1.0;
    final duration = FrostMotion.movement(
      context,
      state.pressed ? FrostMotionKind.fast : FrostMotionKind.base,
    );
    Widget child = widget.builder(context, state);
    child = TweenAnimationBuilder<double>(
      tween: Tween(end: state.focused ? 1 : 0),
      duration: FrostMotion.fade(context, FrostMotionKind.base),
      curve: FrostCurves.base,
      child: child,
      builder: (context, t, child) => CustomPaint(
        foregroundPainter: t == 0
            ? null
            : _FocusOutlinePainter(
                radius: widget.radius,
                t: t,
                inset: widget.insetFocus,
              ),
        painter: t == 0 || widget.insetFocus
            ? null
            : OuterShadowPainter(
                radius: widget.radius,
                shadow: BoxShadow(
                  color: FrostFocus.shadow.color.withValues(
                    alpha: FrostFocus.shadow.color.a * t,
                  ),
                  blurRadius: FrostFocus.shadow.blurRadius,
                  offset: FrostFocus.shadow.offset,
                ),
              ),
        child: RepaintBoundary(child: child),
      ),
    );
    child = AnimatedScale(
      scale: scale,
      duration: duration,
      curve: state.pressed ? FrostCurves.fast : FrostCurves.base,
      child: child,
    );
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: enabled,
        selected: widget.selected,
        label: widget.semanticLabel,
        // Key events bubble from the focused detector up to this handler.
        child: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onKeyEvent: widget.onKeyEvent,
          child: FocusableActionDetector(
            enabled: enabled,
            focusNode: widget.focusNode,
            autofocus: widget.autofocus,
            actions: _actions,
            mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
            onShowFocusHighlight: (value) {
              if (_focused != value) setState(() => _focused = value);
            },
            onFocusChange: widget.onFocusChange,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: enabled ? (_) => _setPressed(true) : null,
              onTapUp: enabled ? (_) => _setPressed(false) : null,
              onTapCancel: enabled ? () => _setPressed(false) : null,
              onTap: widget.onTap,
              onLongPress: widget.onLongPress,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _FocusOutlinePainter extends CustomPainter {
  final double radius, t;
  final bool inset;
  const _FocusOutlinePainter({
    required this.radius,
    required this.t,
    this.inset = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const width = FrostFocus.outlineWidth;
    final grow = inset ? -width / 2 : width / 2 + 1;
    final rect = (Offset.zero & size).inflate(grow);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect,
        Radius.circular((radius + grow).clamp(0, double.infinity)),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = FrostFocus.outlineColor.withValues(alpha: t),
    );
  }

  @override
  bool shouldRepaint(_FocusOutlinePainter old) =>
      radius != old.radius || t != old.t || inset != old.inset;
}
