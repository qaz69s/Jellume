// FrostSurface: the single glass material of the app (spec §3.1, §4, §6.2).
//
// Three tiers (light / medium / heavy) share one implementation that picks a
// render path from the render tier decided once at startup:
//
// * high      shaders available, not low memory: live blur + shader + grain
// * standard  no shader filters: live blur + grain
// * lite      TV, low memory, power saving, high contrast: opaque colour
//
// High contrast (and glass over video without the shader) uses the opaque
// fallback: #202B3D with white ink. Scrolling cards use [FrostMode.ambient],
// which samples the cached ambient backdrop instead of the live scene.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../tv_mode.dart';
import 'ambient.dart';
import 'tokens.dart';

/// Render tier, decided once at startup (spec §6.2).
enum FrostRenderTier { high, standard, lite }

/// Provides the startup render tier. Components only read it.
class FrostRenderScope extends InheritedWidget {
  final FrostRenderTier tier;

  const FrostRenderScope({super.key, required this.tier, required super.child});

  /// Decides the tier once. [highContrast] reflects the platform setting at
  /// launch; surfaces still honour a later high contrast change by falling
  /// back to the opaque material.
  static FrostRenderTier decide({
    required bool television,
    bool lowMemory = false,
    bool powerSave = false,
    bool highContrast = false,
    bool? shaderSupported,
  }) {
    if (television || lowMemory || powerSave || highContrast) {
      return FrostRenderTier.lite;
    }
    final shaders = shaderSupported ?? FrostAssets.shaderReady;
    return shaders ? FrostRenderTier.high : FrostRenderTier.standard;
  }

  static FrostRenderTier of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<FrostRenderScope>();
    if (scope != null) return scope.tier;
    if (TvMode.usesLightweightRendering(context)) return FrostRenderTier.lite;
    return FrostAssets.shaderReady
        ? FrostRenderTier.high
        : FrostRenderTier.standard;
  }

  @override
  bool updateShouldNotify(FrostRenderScope oldWidget) => tier != oldWidget.tier;
}

/// Startup assets: the warmed shader program and the cached grain texture.
abstract final class FrostAssets {
  static ui.FragmentProgram? _program;
  static ui.Image? _grain;
  static Future<void>? _loading;
  static final _grainShaders = <double, ui.ImageShader>{};

  static ui.FragmentProgram? get program => _program;
  static ui.Image? get grain => _grain;

  static bool get shaderReady =>
      _program != null && ui.ImageFilter.isShaderFilterSupported;

  /// Warms the glass shader (FragmentProgram.fromAsset) and generates the
  /// 128×128 grain once. Safe to call repeatedly.
  static Future<void> initialize({bool shaders = true}) =>
      _loading ??= _load(shaders);

  static Future<void> _load(bool shaders) async {
    await ensureGrain();
    if (!shaders || !ui.ImageFilter.isShaderFilterSupported) return;
    try {
      _program = await ui.FragmentProgram.fromAsset(
        'shaders/liquid_glass.frag',
      );
    } catch (error) {
      debugPrint('Frost shader unavailable: ${error.runtimeType}');
    }
  }

  /// Deterministic noise so goldens stay stable.
  static Future<void> ensureGrain() async {
    if (_grain != null) return;
    const size = FrostMaterial.grainSize;
    final pixels = Uint8List(size * size * 4);
    final random = math.Random(0x5EED);
    for (var i = 0; i < size * size; i++) {
      final value = random.nextInt(256);
      // Light and dark specks around zero so the grain never greys the glass.
      final light = value >= 128;
      final channel = light ? 255 : 0;
      pixels[i * 4] = channel;
      pixels[i * 4 + 1] = channel;
      pixels[i * 4 + 2] = channel;
      pixels[i * 4 + 3] = ((value - 128).abs() * 2).clamp(0, 255);
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(pixels);
    final descriptor = ui.ImageDescriptor.raw(
      buffer,
      width: size,
      height: size,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    final codec = await descriptor.instantiateCodec();
    final frame = await codec.getNextFrame();
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
    _grain = frame.image;
  }

  /// One tiled shader per device pixel ratio, so a grain speck is one
  /// physical pixel.
  static ui.ImageShader? grainShader(double devicePixelRatio) {
    final image = _grain;
    if (image == null) return null;
    return _grainShaders.putIfAbsent(devicePixelRatio, () {
      final scale = 1 / devicePixelRatio;
      final matrix = Float64List(16)
        ..[0] = scale
        ..[5] = scale
        ..[10] = 1
        ..[15] = 1;
      return ui.ImageShader(
        image,
        TileMode.repeated,
        TileMode.repeated,
        matrix,
      );
    });
  }

  @visibleForTesting
  static void debugReset() {
    _program = null;
    _loading = null;
    _grainShaders.clear();
  }
}

/// How a surface obtains what lies behind it.
enum FrostMode {
  /// Live backdrop blur. Keep at most three on one screen.
  live,

  /// "Static frost": samples the cached ambient backdrop. Use in scrolling
  /// lists (continue watching, episodes, search results, settings groups).
  ambient,

  /// Tint, grain and rim only, sampling nothing. For small keys and badges
  /// that sit on artwork inside scrolling cards, and keys nested in another
  /// over-video surface.
  tint,
}

/// Shares one backdrop capture between the live surfaces below it.
class FrostBackdropGroup extends StatelessWidget {
  final Widget child;
  const FrostBackdropGroup({super.key, required this.child});

  @override
  Widget build(BuildContext context) => BackdropGroup(child: child);
}

/// The frost material itself.
class FrostSurface extends StatefulWidget {
  final FrostTier tier;
  final double radius;
  final bool overVideo;
  final FrostMode mode;
  final EdgeInsetsGeometry padding;
  final bool shadow;
  final Widget? child;

  const FrostSurface({
    super.key,
    this.tier = FrostTier.light,
    this.radius = FrostRadii.card,
    this.overVideo = false,
    this.mode = FrostMode.live,
    this.padding = EdgeInsets.zero,
    this.shadow = true,
    this.child,
  });

  /// Whether this surface currently draws the opaque fallback.
  static bool usesFallback(BuildContext context, {bool overVideo = false}) {
    if (MediaQuery.highContrastOf(context)) return true;
    return overVideo &&
        FrostRenderScope.of(context) != FrostRenderTier.lite &&
        !FrostAssets.shaderReady;
  }

  /// The ink colour to use on a surface of [tier] in this context.
  static Color foregroundOf(
    BuildContext context,
    FrostTier tier, {
    bool overVideo = false,
  }) {
    final light =
        !overVideo && Theme.of(context).brightness == Brightness.light;
    if (usesFallback(context, overVideo: overVideo)) {
      return light ? FrostColors.lightText : FrostColors.textPrimary;
    }
    if (light) return FrostColors.lightText;
    return FrostMaterial.of(tier).foreground;
  }

  @override
  State<FrostSurface> createState() => _FrostSurfaceState();
}

class _FrostSurfaceState extends State<FrostSurface> {
  static final _filters = <(double, bool), ui.ImageFilter>{};
  ui.FragmentShader? _shader;
  ui.ImageFilter? _videoFilter;
  ({double radius, double dpr})? _lens;

  static ui.ImageFilter _baseFilter(double sigma) =>
      _filters.putIfAbsent((sigma, false), () {
        return ui.ImageFilter.compose(
          outer: _saturation(FrostMaterial.saturation),
          inner: ui.ImageFilter.blur(
            sigmaX: sigma,
            sigmaY: sigma,
            tileMode: TileMode.clamp,
          ),
        );
      });

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  ui.ImageFilter _videoShaderFilter(double dpr) {
    final program = FrostAssets.program!;
    final lens = (radius: widget.radius * dpr, dpr: dpr);
    if (_shader == null) {
      _shader = program.fragmentShader();
      _videoFilter = null;
    }
    if (_videoFilter == null || _lens != lens) {
      _lens = lens;
      // Uniforms after the engine-supplied size: radius, pixel ratio, mode.
      // Mode 1 enables highlight compression (0.7) and the 16 % milky veil.
      _shader!
        ..setFloat(2, lens.radius)
        ..setFloat(3, dpr)
        ..setFloat(4, 1);
      _videoFilter = ui.ImageFilter.compose(
        outer: ui.ImageFilter.shader(_shader!),
        inner: _baseFilter(FrostMaterial.videoSigma),
      );
    }
    return _videoFilter!;
  }

  @override
  Widget build(BuildContext context) {
    final spec = FrostMaterial.of(widget.tier);
    final renderTier = FrostRenderScope.of(context);
    final fallback = FrostSurface.usesFallback(
      context,
      overVideo: widget.overVideo,
    );
    final lightTheme =
        !widget.overVideo && Theme.of(context).brightness == Brightness.light;
    final foreground = FrostSurface.foregroundOf(
      context,
      widget.tier,
      overVideo: widget.overVideo,
    );
    final radius = BorderRadius.circular(widget.radius);

    Widget content = Padding(
      padding: widget.padding,
      child: widget.child ?? const SizedBox.shrink(),
    );
    content = IconTheme.merge(
      data: IconThemeData(
        color: foreground,
        shadows: widget.overVideo
            ? const [FrostMaterial.videoTextShadow]
            : null,
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          color: foreground,
          shadows: widget.overVideo
              ? const [FrostMaterial.videoTextShadow]
              : null,
        ),
        child: content,
      ),
    );

    if (fallback || renderTier == FrostRenderTier.lite) {
      final color = fallback
          ? (lightTheme
                ? FrostColors.lightFallbackSurface
                : FrostColors.fallbackSurface)
          : (lightTheme ? FrostColors.lightFallbackSurface : spec.liteColor);
      return RepaintBoundary(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: radius,
            border: Border.all(
              color: fallback
                  ? FrostColors.fallbackBorder
                  : spec.borderColor.withValues(alpha: spec.borderAlpha * .6),
              width: FrostMaterial.borderWidth,
            ),
          ),
          child: content,
        ),
      );
    }

    final dpr = MediaQuery.devicePixelRatioOf(context);
    final gradient = lightTheme
        ? FrostMaterial.lightModeGradient
        : spec.gradient;
    final painted = CustomPaint(
      painter: _FrostFillPainter(
        gradient: gradient,
        grain: FrostAssets.grainShader(dpr),
        grainOpacity: spec.grainOpacity,
        radius: widget.radius,
      ),
      foregroundPainter: _FrostRimPainter(
        radius: widget.radius,
        border: spec.borderColor,
      ),
      child: content,
    );

    final Widget backdrop;
    if (widget.mode == FrostMode.tint) {
      // Tint samples nothing, also over video: keys nested inside the player
      // capsule must not stack a second live blur on the capsule's own.
      backdrop = painted;
    } else if (widget.mode == FrostMode.ambient && !widget.overVideo) {
      final ambient = AmbientScope.maybeOf(context);
      backdrop = _AmbientSlice(
        image: ambient?.image,
        backdropKey: ambient?.boxKey,
        child: painted,
      );
    } else {
      final useShader =
          widget.overVideo &&
          renderTier == FrostRenderTier.high &&
          FrostAssets.shaderReady;
      final filter = useShader
          ? _videoShaderFilter(dpr)
          : _baseFilter(
              widget.overVideo ? FrostMaterial.videoSigma : spec.sigma,
            );
      backdrop = BackdropFilter.grouped(filter: filter, child: painted);
    }

    return RepaintBoundary(
      child: CustomPaint(
        painter: widget.shadow
            ? OuterShadowPainter(
                radius: widget.radius,
                shadow: FrostMaterial.shadow,
              )
            : null,
        child: ClipRRect(borderRadius: radius, child: backdrop),
      ),
    );
  }
}

/// Paints a box shadow only outside the rounded rect, so it never shows
/// through translucent glass.
class OuterShadowPainter extends CustomPainter {
  final double radius;
  final BoxShadow shadow;
  const OuterShadowPainter({required this.radius, required this.shadow});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || shadow.color.a == 0) return;
    final rect = Offset.zero & size;
    final r = math.min(radius, size.shortestSide / 2);
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(r));
    final reach =
        shadow.blurRadius * 2 +
        shadow.spreadRadius.abs() +
        shadow.offset.distance;
    canvas.save();
    canvas.clipPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(rect.inflate(reach)),
        Path()..addRRect(shape),
      ),
    );
    canvas.drawRRect(
      shape.shift(shadow.offset).inflate(shadow.spreadRadius),
      shadow.toPaint(),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(OuterShadowPainter old) =>
      radius != old.radius || shadow != old.shadow;
}

/// Saturation as a colour matrix using Rec. 709 luminance.
ui.ColorFilter _saturation(double s) {
  const r = .2126, g = .7152, b = .0722;
  final i = 1 - s;
  return ui.ColorFilter.matrix([
    r * i + s, g * i, b * i, 0, 0, //
    r * i, g * i + s, b * i, 0, 0, //
    r * i, g * i, b * i + s, 0, 0, //
    0, 0, 0, 1, 0,
  ]);
}

class _FrostFillPainter extends CustomPainter {
  final List<Color> gradient;
  final ui.ImageShader? grain;
  final double grainOpacity, radius;

  const _FrostFillPainter({
    required this.gradient,
    required this.grain,
    required this.grainOpacity,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
          stops: FrostMaterial.gradientStops,
        ).createShader(rect),
    );
    final grain = this.grain;
    if (grain != null && grainOpacity > 0) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = grain
          ..color = Color.fromRGBO(0, 0, 0, grainOpacity),
      );
    }
  }

  @override
  bool shouldRepaint(_FrostFillPainter old) =>
      !listEquals(gradient, old.gradient) ||
      grain != old.grain ||
      grainOpacity != old.grainOpacity;
}

/// 1 dp border, top inner highlight (white 38 %) and bottom inner shade
/// (white 6 %). Painted, never laid out.
class _FrostRimPainter extends CustomPainter {
  final double radius;
  final Color border;
  const _FrostRimPainter({required this.radius, required this.border});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final r = math.min(radius, size.shortestSide / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(1.5), Radius.circular(r - 1)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            FrostMaterial.topHighlight,
            Color(0x00FFFFFF),
            Color(0x00FFFFFF),
            FrostMaterial.bottomHighlight,
          ],
          stops: [0, .25, .75, 1],
        ).createShader(rect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(.5), Radius.circular(r)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = FrostMaterial.borderWidth
        ..color = border,
    );
  }

  @override
  bool shouldRepaint(_FrostRimPainter old) =>
      radius != old.radius || border != old.border;
}

/// Paints the part of the cached ambient backdrop that lies behind this box.
class _AmbientSlice extends SingleChildRenderObjectWidget {
  final ui.Image? image;
  final GlobalKey? backdropKey;

  const _AmbientSlice({
    required this.image,
    required this.backdropKey,
    super.child,
  });

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderAmbientSlice(image, backdropKey);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderAmbientSlice renderObject,
  ) {
    renderObject
      ..image = image
      ..backdropKey = backdropKey;
  }
}

class _RenderAmbientSlice extends RenderProxyBox {
  _RenderAmbientSlice(this._image, this._backdropKey);

  ui.Image? _image;
  set image(ui.Image? value) {
    if (identical(value, _image)) return;
    _image = value;
    markNeedsPaint();
  }

  GlobalKey? _backdropKey;
  set backdropKey(GlobalKey? value) {
    if (value == _backdropKey) return;
    _backdropKey = value;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final image = _image;
    final backdrop = _backdropKey?.currentContext?.findRenderObject();
    if (image != null &&
        backdrop is RenderBox &&
        backdrop.attached &&
        backdrop.hasSize &&
        hasSize) {
      final delta =
          localToGlobal(Offset.zero) - backdrop.localToGlobal(Offset.zero);
      final area = (offset - delta) & backdrop.size;
      final canvas = context.canvas;
      canvas.save();
      canvas.clipRect(offset & size);
      paintAmbientImage(canvas, area, image);
      canvas.restore();
    }
    super.paint(context, offset);
  }
}
