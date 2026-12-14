// Design tokens for the "雾玻璃" (frost glass) language.
//
// Every colour, type size, spacing step, radius, duration and focus value
// used by `lib/ui/design/` lives here. Pages and components must read these
// tokens instead of hard-coding values.

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

/// Colours (spec §3.3). Dark is primary; light tokens are kept for phase 8.
abstract final class FrostColors {
  /// Base colour when no poster drives the ambient backdrop.
  static const bgBase = Color(0xFF0A0E15);

  static const textPrimary = Color(0xFFFFFFFF);

  /// White 68 %.
  static const textSecondary = Color(0xADFFFFFF);

  /// White 55 %.
  static const textTertiary = Color(0x8CFFFFFF);

  /// Search highlight, cursor, links and the outer focus glow.
  static const accent = Color(0xFF9CCFFF);

  /// Switch track when on.
  static const toggleOn = Color(0xFF4DA3FF);

  /// Online status dot.
  static const success = Color(0xFF5BE38F);

  /// The single primary action: solid white with dark ink.
  static const primaryFill = Color(0xFFFFFFFF);
  static const onPrimary = Color(0xFF0B1220);

  /// Opaque surface used when shaders are unavailable or high contrast is on.
  static const fallbackSurface = Color(0xFF202B3D);
  static const fallbackBorder = Color(0xFF526176);

  /// Cool grey used in the middle stop of Frost 1 / Frost 2.
  static const coolGrey = Color(0xFF8E9AAE);

  /// Deep blue-black for the ambient readability overlay.
  static const ambientShade = Color(0xFF05080F);

  /// Divider inside list groups (white 8 %).
  static const divider = Color(0x14FFFFFF);

  /// Ink on light surfaces (heavy frost, light mode).
  static const inkDark = Color(0xFF0B1220);

  // Light mode (phase 8): white 78 % -> light blue 46 % -> white 62 %.
  static const lightBlue = Color(0xFFDCE8F7);
  static const lightText = Color(0xFF0B1220);
  static const lightTextSecondary = Color(0xA60B1220);
  static const lightFallbackSurface = Color(0xFFEEF3FA);
  static const lightBgBase = Color(0xFFE9EEF5);
}

/// The three frost tiers (spec §3.1).
enum FrostTier {
  /// Frost 1: navigation, cards, list groups, chips.
  light,

  /// Frost 2: search field, profile card, dialogs, player settings panel.
  medium,

  /// Frost 3: play / pause key, small play key on cards.
  heavy,
}

/// The material values of one tier.
class FrostTierSpec {
  final double sigma;

  /// Top-left -> middle -> bottom-right gradient.
  final List<Color> gradient;
  final double borderAlpha;
  final double grainOpacity;

  /// Default ink placed on the surface.
  final Color foreground;

  /// Opaque approximation for the lightweight (no blur) tier.
  final Color liteColor;

  const FrostTierSpec({
    required this.sigma,
    required this.gradient,
    required this.borderAlpha,
    required this.grainOpacity,
    required this.foreground,
    required this.liteColor,
  });

  Color get borderColor => Color.fromRGBO(255, 255, 255, borderAlpha);
}

abstract final class FrostMaterial {
  static const gradientStops = [0.0, 0.5, 1.0];

  static const light = FrostTierSpec(
    sigma: 30,
    gradient: [Color(0x3DFFFFFF), Color(0x1A8E9AAE), Color(0x29FFFFFF)],
    borderAlpha: .24,
    grainOpacity: .07,
    foreground: FrostColors.textPrimary,
    liteColor: Color(0xFF232E40),
  );

  static const medium = FrostTierSpec(
    sigma: 30,
    gradient: [Color(0x52FFFFFF), Color(0x298E9AAE), Color(0x38FFFFFF)],
    borderAlpha: .28,
    grainOpacity: .07,
    foreground: FrostColors.textPrimary,
    liteColor: Color(0xFF2E3A4E),
  );

  static const heavy = FrostTierSpec(
    sigma: 24,
    gradient: [Color(0x8CFFFFFF), Color(0x4DFFFFFF), Color(0x6BFFFFFF)],
    borderAlpha: .60,
    grainOpacity: .05,
    foreground: FrostColors.inkDark,
    liteColor: Color(0xFFB9C2D0),
  );

  static FrostTierSpec of(FrostTier tier) => switch (tier) {
    FrostTier.light => light,
    FrostTier.medium => medium,
    FrostTier.heavy => heavy,
  };

  /// Light-mode material shared by all tiers (spec §3.3, phase 8).
  static const lightModeGradient = [
    Color(0xC7FFFFFF),
    Color(0x75DCE8F7),
    Color(0x9EFFFFFF),
  ];

  // Shared rules.
  static const saturation = 1.3;
  static const topHighlight = Color(0x61FFFFFF); // white 38 %
  static const bottomHighlight = Color(0x0FFFFFFF); // white 6 %
  static const borderWidth = 1.0;
  static const shadow = BoxShadow(
    color: Color(0x47000000), // black 28 %
    offset: Offset(0, 12),
    blurRadius: 32,
  );

  // Glass over video (player) uses the shader path.
  static const videoSigma = 26.0;
  static const videoHighlightCompression = .7;
  static const videoMilk = .16;
  static const videoTextShadow = Shadow(
    color: Color(0x66000000), // black 40 %
    blurRadius: 6,
  );

  /// Grain texture edge length in pixels.
  static const grainSize = 128;
}

/// Ambient backdrop values (spec §3.2).
abstract final class FrostAmbient {
  static const posterWidth = 64;
  static const sigma = 70.0;

  /// The width in logical pixels σ70 refers to; the blur is scaled to the
  /// 64 px bitmap so the result matches a full-width blur on a phone.
  static const referenceWidth = 390.0;
  static const brightness = .62;
  static const saturation = 1.5;
  static const cacheEntries = 20;
  static const cacheBytes = 8 * 1024 * 1024;
  static const overlayTop = Color(0x2605080F); // 15 %
  static const overlayBottom = Color(0x8C05080F); // 55 %
}

/// Type scale (spec §3.4). Numbers are always tabular.
abstract final class FrostType {
  static const _tabular = [FontFeature.tabularFigures()];

  /// TV renders all type ×1.6.
  static const tvScale = 1.6;

  static const display = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.2,
    fontFeatures: _tabular,
  );
  static const h1 = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.2,
    fontFeatures: _tabular,
  );
  static const h2 = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w700,
    height: 1.3,
    fontFeatures: _tabular,
  );
  static const bodyLarge = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.35,
    fontFeatures: _tabular,
  );
  static const body = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w400,
    height: 1.65,
    fontFeatures: _tabular,
  );
  static const caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.35,
    fontFeatures: _tabular,
  );
  static const micro = TextStyle(
    fontSize: 10.5,
    fontWeight: FontWeight.w500,
    height: 1.3,
    fontFeatures: _tabular,
  );

  static TextStyle scaled(TextStyle style, {required bool television}) =>
      television ? style.copyWith(fontSize: style.fontSize! * tvScale) : style;
}

/// Spacing on a 4 dp grid (spec §3.5).
abstract final class FrostSpacing {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const pageInset = 20.0;
  static const tvPageInset = 64.0;
}

/// Corner radii (spec §3.5). Capsules use half of their height.
abstract final class FrostRadii {
  static const card = 20.0;
  static const poster = 14.0;
  static const thumbnail = 12.0;
  static const input = 18.0;
  static const dialog = 28.0;
  static const carousel = 30.0;

  static double capsule(double height) => height / 2;
}

/// Sizes (spec §3.5).
abstract final class FrostSizes {
  static const minTouch = 44.0;
  static const primaryHeight = 52.0;
  static const primaryMinHeight = 48.0;
  static const tabBarHeight = 64.0;
  static const tabBarBottomGap = 24.0;
  static const icon = 22.0;
  static const iconStroke = 1.9;
  static const sidePanelWidth = 360.0;
  static const searchHeight = 56.0;
  static const chipHeight = 36.0;
}

/// Motion (spec §3.7).
abstract final class FrostDurations {
  static const fast = Duration(milliseconds: 120);
  static const base = Duration(milliseconds: 220);
  static const slow = Duration(milliseconds: 320);
  static const ambient = Duration(milliseconds: 400);
  static const page = Duration(milliseconds: 300);
  static const imageFade = Duration(milliseconds: 200);
  static const tvFocusDebounce = Duration(milliseconds: 150);
  static const carouselInterval = Duration(seconds: 6);
  static const searchDebounce = Duration(milliseconds: 250);
}

abstract final class FrostCurves {
  static const fast = Curves.easeOut;
  static const base = Curves.easeOutCubic;
  static const slow = Curves.easeInOutCubic;
  static const ambient = Curves.linear;
}

abstract final class FrostPress {
  static const scale = .96;

  /// Controls only fade and translate by at most this distance.
  static const maxControlOffset = 12.0;
}

/// Focus (spec §3.8).
abstract final class FrostFocus {
  static const outlineWidth = 3.0;
  static const outlineColor = Color(0xFFFFFFFF);
  static const scale = 1.08;
  static const duration = Duration(milliseconds: 220);
  static const shadow = BoxShadow(
    color: Color(0x8C000000),
    blurRadius: 24,
    offset: Offset(0, 10),
  );

  /// Inputs: accent outline and a 4 dp outer glow (spec §5.6).
  static const inputGlow = BoxShadow(
    color: Color(0x599CCFFF),
    blurRadius: 0,
    spreadRadius: 4,
  );
}
