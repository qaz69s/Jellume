// FrostSheet: one component for the bottom sheet (portrait) and the side
// panel (landscape, TV), switched by orientation (spec §4).
//
// Frost 2 material. Back / Escape / the barrier close it; focus returns to
// the control that opened it because the previous route keeps its focus.
import 'package:flutter/widgets.dart';

import '../../l10n/strings.dart';
import '../tv_mode.dart';
import 'frost.dart';
import 'frost_button.dart';
import 'icons.dart';
import 'motion.dart';
import 'tokens.dart';

/// Whether a sheet opens as the side panel in this context.
bool frostSheetUsesSidePanel(BuildContext context) =>
    TvMode.of(context) ||
    MediaQuery.orientationOf(context) == Orientation.landscape;

Future<T?> showFrostSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  String? title,
}) => Navigator.of(context).push(
  _FrostSheetRoute<T>(
    builder: builder,
    title: title,
    barrierLabel: context.tr('关闭'),
  ),
);

class _FrostSheetRoute<T> extends PopupRoute<T> {
  final WidgetBuilder builder;
  final String? title;
  @override
  final String barrierLabel;

  _FrostSheetRoute({
    required this.builder,
    required this.title,
    required this.barrierLabel,
  });

  @override
  Color get barrierColor => const Color(0x66000000);

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => FrostDurations.slow;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => FrostSheet(
    title: title,
    child: Builder(builder: builder),
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (FrostMotion.lightweight(context)) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: FrostCurves.slow,
      reverseCurve: FrostCurves.slow.flipped,
    );
    Widget result = FadeTransition(opacity: curved, child: child);
    if (!FrostMotion.reduced(context)) {
      final side = frostSheetUsesSidePanel(context);
      result = SlideTransition(
        position: Tween(
          begin: side ? const Offset(.08, 0) : const Offset(0, .08),
          end: Offset.zero,
        ).animate(curved),
        child: result,
      );
    }
    return result;
  }
}

/// The sheet frame. Usable on its own, e.g. as the player settings panel.
class FrostSheet extends StatelessWidget {
  final String? title;
  final Widget child;
  final bool overVideo;

  /// Wraps [child] in a scroll view. Pass false when the child scrolls
  /// itself (a ListView of options).
  final bool scrollable;

  /// Portrait height cap as a fraction of the screen. The player keeps it
  /// lower so the video stays visible above the sheet.
  final double maxHeightFactor;

  /// Wraps the header row so callers can find its focusable close key.
  final FocusNode? headerFocusNode;

  const FrostSheet({
    super.key,
    required this.child,
    this.title,
    this.overVideo = false,
    this.scrollable = true,
    this.maxHeightFactor = .85,
    this.headerFocusNode,
  });

  @override
  Widget build(BuildContext context) {
    final side = frostSheetUsesSidePanel(context);
    final padding = MediaQuery.paddingOf(context);
    const gap = FrostSpacing.xs;
    final body = FrostSurface(
      tier: FrostTier.medium,
      radius: FrostRadii.dialog,
      overVideo: overVideo,
      child: SafeArea(
        top: false,
        bottom: !side,
        left: false,
        right: false,
        child: Column(
          mainAxisSize: side ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!side)
              const Padding(
                padding: EdgeInsets.only(top: FrostSpacing.xs),
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color(0x4DFFFFFF),
                      borderRadius: BorderRadius.all(Radius.circular(2)),
                    ),
                    child: SizedBox(width: 36, height: 4),
                  ),
                ),
              ),
            if (title != null)
              Focus(
                focusNode: headerFocusNode,
                canRequestFocus: false,
                skipTraversal: true,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    FrostSpacing.lg,
                    FrostSpacing.sm,
                    FrostSpacing.sm,
                    FrostSpacing.xxs,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(title!, style: FrostType.h2),
                        ),
                      ),
                      FrostButton.circle(
                        icon: FrostGlyph.close,
                        size: FrostSizes.minTouch,
                        semanticLabel: context.tr('关闭'),
                        mode: FrostMode.ambient,
                        onPressed: () => Navigator.maybePop(context),
                      ),
                    ],
                  ),
                ),
              ),
            Flexible(
              child: scrollable
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        FrostSpacing.lg,
                        FrostSpacing.xs,
                        FrostSpacing.lg,
                        FrostSpacing.lg,
                      ),
                      child: child,
                    )
                  : child,
            ),
          ],
        ),
      ),
    );
    if (side) {
      return Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            gap,
            padding.top + gap,
            padding.right + gap,
            padding.bottom + gap,
          ),
          child: SizedBox(width: FrostSizes.sidePanelWidth, child: body),
        ),
      );
    }
    return Align(
      alignment: Alignment.bottomCenter,
      // Hug the sheet under loose constraints (inside a modal bottom sheet
      // route); a full-screen route's tight constraints are unaffected.
      heightFactor: 1,
      child: Padding(
        padding: const EdgeInsets.all(gap),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 640,
            maxHeight: MediaQuery.sizeOf(context).height * maxHeightFactor,
          ),
          child: body,
        ),
      ),
    );
  }
}
