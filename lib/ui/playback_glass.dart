import 'package:material_ui/material_ui.dart';

import 'design/frost.dart';
import 'design/tokens.dart';
import 'theme.dart';
import 'tv_mode.dart';

// Keep video overlays independent of the browsing surface brightness.
ThemeData playbackTheme(ThemeData host) {
  final night = host.brightness == Brightness.dark;
  final foreground = night ? const Color(0xffe7edf7) : const Color(0xff202b3d);
  return ThemeData(
    useMaterial3: true,
    platform: host.platform,
    colorScheme: host.colorScheme.copyWith(
      surface: night ? const Color(0xff101827) : const Color(0xffedf2f8),
      onSurface: foreground,
    ),
    textTheme: (night ? ThemeData.dark() : ThemeData.light()).textTheme.apply(
      bodyColor: foreground,
      displayColor: foreground,
    ),
    splashFactory: NoSplash.splashFactory,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      ),
    ),
  );
}

/// Compatibility wrapper for glass drawn over video.
///
/// The player itself now uses [FrostSurface] with `overVideo` directly (spec
/// §3.2, §5.7). This wrapper remains for callers that still pass
/// `GlassEffect.playback` to the shared [Glass] (feedback panes, the DLNA
/// picker and TV sheets) and forwards to the same frost material, so no
/// second over-video glass implementation is left in the app. It is removed
/// with the other compatibility wrappers in phase 5.
class PlaybackGlass extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool dark, prominent, _controls;

  const PlaybackGlass({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 28,
    this.dark = false,
    this.prominent = false,
  }) : _controls = false;

  const PlaybackGlass.controls({
    super.key,
    required this.child,
    required this.radius,
    this.padding = EdgeInsets.zero,
  }) : dark = true,
       prominent = true,
       _controls = true;

  /// The frost shader is warmed by [FrostAssets.initialize] at startup.
  static Future<void> initialize() async {}

  @override
  Widget build(BuildContext context) {
    Widget content = glassForeground(
      context,
      true,
      Material(type: MaterialType.transparency, child: child),
    );
    if (!TvMode.of(context)) {
      // Over-video frost always carries white ink with the soft shadow.
      final ink = FrostSurface.foregroundOf(
        context,
        FrostTier.medium,
        overVideo: true,
      );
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
      tier: _controls ? FrostTier.light : FrostTier.medium,
      radius: radius,
      overVideo: true,
      padding: padding,
      child: content,
    );
  }
}
