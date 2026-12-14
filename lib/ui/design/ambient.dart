// AmbientBackdrop: the poster-coloured page background (spec §3.2, §6.4).
//
// The focused item's poster is decoded at 64 px wide, blurred (σ70 at phone
// width), dimmed to 62 % and saturated ×1.5 exactly once, offscreen, into a
// small cached bitmap. Bitmaps are kept in an LRU keyed by item id (at most
// 20 entries and 8 MB). Switching items cross-fades for 400 ms and keeps the
// previous backdrop until the new one is ready. Nothing is blurred per frame.
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'motion.dart';
import 'tokens.dart';

/// LRU of rendered ambient bitmaps.
class AmbientCache {
  final int maxEntries, maxBytes;
  AmbientCache({
    this.maxEntries = FrostAmbient.cacheEntries,
    this.maxBytes = FrostAmbient.cacheBytes,
  });

  static final instance = AmbientCache();

  final _entries = <String, ui.Image>{};
  final _pending = <String, Future<ui.Image?>>{};
  int _bytes = 0;

  int get length => _entries.length;
  int get bytes => _bytes;
  Iterable<String> get keys => _entries.keys;

  static int _sizeOf(ui.Image image) => image.width * image.height * 4;

  /// Returns a handle the caller must dispose, and marks [id] recently used.
  ui.Image? peek(String id) {
    final image = _entries.remove(id);
    if (image == null) return null;
    _entries[id] = image;
    return image.clone();
  }

  bool contains(String id) => _entries.containsKey(id);

  void _store(String id, ui.Image image) {
    final old = _entries.remove(id);
    if (old != null) {
      _bytes -= _sizeOf(old);
      old.dispose();
    }
    _entries[id] = image;
    _bytes += _sizeOf(image);
    while (_entries.length > maxEntries ||
        (_bytes > maxBytes && _entries.length > 1)) {
      final key = _entries.keys.first;
      final evicted = _entries.remove(key)!;
      _bytes -= _sizeOf(evicted);
      // Displayed backdrops hold their own clones, so this is safe.
      evicted.dispose();
    }
  }

  /// Renders [source] into the cache under [id]. [source] is not disposed.
  Future<void> render(String id, ui.Image source) async {
    _store(id, await renderAmbientBitmap(source));
  }

  /// Decodes [poster] at 64 px wide and renders it once. Concurrent calls
  /// for one id share the work. Returns a handle the caller must dispose.
  Future<ui.Image?> resolve(String id, ImageProvider poster) {
    final cached = peek(id);
    if (cached != null) return SynchronousFuture(cached);
    final pending = _pending[id] ??= _decodeAndRender(
      id,
      poster,
    ).whenComplete(() => _pending.remove(id));
    return pending.then((_) => peek(id));
  }

  Future<ui.Image?> _decodeAndRender(String id, ImageProvider poster) async {
    final completer = Completer<ui.Image?>();
    final stream = ResizeImage(
      poster,
      width: FrostAmbient.posterWidth,
      allowUpscaling: true,
    ).resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        if (!completer.isCompleted) completer.complete(info.image.clone());
        info.dispose();
        stream.removeListener(listener);
      },
      onError: (error, stack) {
        if (!completer.isCompleted) completer.complete(null);
        stream.removeListener(listener);
      },
    );
    stream.addListener(listener);
    final source = await completer.future;
    if (source == null) return null;
    try {
      await render(id, source);
    } finally {
      source.dispose();
    }
    return null;
  }

  void clear() {
    for (final image in _entries.values) {
      image.dispose();
    }
    _entries.clear();
    _bytes = 0;
  }
}

/// Brightness 62 % on top of saturation ×1.5 (Rec. 709 luminance).
List<double> _ambientMatrix() {
  const s = FrostAmbient.saturation, k = FrostAmbient.brightness;
  const r = .2126, g = .7152, b = .0722;
  const i = 1 - s;
  return [
    (r * i + s) * k, g * i * k, b * i * k, 0, 0, //
    r * i * k, (g * i + s) * k, b * i * k, 0, 0, //
    r * i * k, g * i * k, (b * i + s) * k, 0, 0, //
    0, 0, 0, 1, 0,
  ];
}

/// Renders the blurred, dimmed and saturated 64 px bitmap. Runs once per item.
Future<ui.Image> renderAmbientBitmap(ui.Image source) async {
  const width = FrostAmbient.posterWidth;
  final height = math.max(
    1,
    (width * source.height / math.max(1, source.width)).round(),
  );
  // σ70 refers to a phone-width backdrop; scale it to the bitmap.
  const sigma = FrostAmbient.sigma * width / FrostAmbient.referenceWidth;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final dst = Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
  canvas.drawImageRect(
    source,
    Rect.fromLTWH(0, 0, source.width.toDouble(), source.height.toDouble()),
    dst,
    Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = ColorFilter.matrix(_ambientMatrix())
      ..imageFilter = ui.ImageFilter.blur(
        sigmaX: sigma,
        sigmaY: sigma,
        tileMode: TileMode.mirror,
      ),
  );
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(width, height);
  } finally {
    picture.dispose();
  }
}

/// Paints [image] covering [rect] followed by the 15 % → 55 % deep
/// blue-black readability overlay.
void paintAmbientImage(Canvas canvas, Rect rect, ui.Image? image) {
  if (image != null) {
    paintImage(
      canvas: canvas,
      rect: rect,
      image: image,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.low,
    );
  }
  paintAmbientOverlay(canvas, rect);
}

void paintAmbientOverlay(Canvas canvas, Rect rect) {
  canvas.drawRect(
    rect,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [FrostAmbient.overlayTop, FrostAmbient.overlayBottom],
      ).createShader(rect),
  );
}

/// What [FrostMode.ambient] surfaces sample.
class AmbientScope extends InheritedWidget {
  final ui.Image? image;
  final GlobalKey boxKey;

  const AmbientScope({
    super.key,
    required this.image,
    required this.boxKey,
    required super.child,
  });

  static AmbientScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AmbientScope>();

  @override
  bool updateShouldNotify(AmbientScope oldWidget) =>
      !identical(image, oldWidget.image) || boxKey != oldWidget.boxKey;
}

/// The page background. Put it at the bottom of each page's stack.
class AmbientBackdrop extends StatefulWidget {
  /// The focused item. `null` shows `bg.base`.
  final String? itemId;
  final ImageProvider? poster;
  final Widget child;
  final AmbientCache? cache;

  const AmbientBackdrop({
    super.key,
    required this.itemId,
    required this.poster,
    required this.child,
    this.cache,
  });

  @override
  State<AmbientBackdrop> createState() => _AmbientBackdropState();
}

class _AmbientBackdropState extends State<AmbientBackdrop>
    with SingleTickerProviderStateMixin {
  final _boxKey = GlobalKey(debugLabel: 'ambient-backdrop');
  late final AnimationController _fade = AnimationController(
    vsync: this,
    value: 1,
  );
  ui.Image? _current, _previous;
  String? _currentId;
  int _request = 0;

  AmbientCache get _cache => widget.cache ?? AmbientCache.instance;

  @override
  void initState() {
    super.initState();
    _fade.addStatusListener((status) {
      if (status == AnimationStatus.completed && _previous != null) {
        _previous!.dispose();
        _previous = null;
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _fade.duration = FrostMotion.fade(context, FrostMotionKind.ambient);
    if (_currentId == null && _request == 0) _load(initial: true);
  }

  @override
  void didUpdateWidget(AmbientBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.itemId != widget.itemId ||
        oldWidget.poster != widget.poster) {
      _load();
    }
  }

  void _load({bool initial = false}) {
    final request = ++_request;
    final id = widget.itemId;
    final poster = widget.poster;
    if (id == null) {
      _show(null, null, animate: !initial);
      return;
    }
    if (id == _currentId) return;
    final hit = _cache.peek(id);
    if (hit != null) {
      _show(id, hit, animate: !initial);
      return;
    }
    if (poster == null) {
      _show(null, null, animate: !initial);
      return;
    }
    // Keep the previous backdrop on screen until the new one is ready.
    _cache.resolve(id, poster).then((image) {
      if (!mounted || request != _request) {
        image?.dispose();
        return;
      }
      if (image != null) _show(id, image, animate: true);
    });
  }

  void _show(String? id, ui.Image? image, {required bool animate}) {
    _previous?.dispose();
    _previous = animate ? _current : null;
    if (!animate) _current?.dispose();
    _current = image;
    _currentId = id;
    if (animate && _fade.duration != Duration.zero) {
      _fade.forward(from: 0);
    } else {
      _previous?.dispose();
      _previous = null;
      _fade.value = 1;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _fade.dispose();
    _current?.dispose();
    _previous?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      RepaintBoundary(
        child: CustomPaint(
          key: _boxKey,
          painter: _AmbientPainter(
            current: _current,
            previous: _previous,
            fade: _fade,
          ),
        ),
      ),
      AmbientScope(image: _current, boxKey: _boxKey, child: widget.child),
    ],
  );
}

class _AmbientPainter extends CustomPainter {
  final ui.Image? current, previous;
  final Animation<double> fade;
  _AmbientPainter({
    required this.current,
    required this.previous,
    required this.fade,
  }) : super(repaint: fade);

  void _layer(Canvas canvas, Rect rect, ui.Image? image, double opacity) {
    if (image == null || opacity <= 0) return;
    canvas.saveLayer(
      rect,
      Paint()..color = Color.fromRGBO(0, 0, 0, opacity.clamp(0.0, 1.0)),
    );
    paintImage(
      canvas: canvas,
      rect: rect,
      image: image,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.low,
    );
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = FrostColors.bgBase);
    final t = FrostCurves.ambient.transform(fade.value);
    if (previous != null && t < 1) {
      _layer(canvas, rect, previous, current == null ? 1 - t : 1);
    }
    _layer(canvas, rect, current, previous == null ? 1 : t);
    paintAmbientOverlay(canvas, rect);
  }

  @override
  bool shouldRepaint(_AmbientPainter old) =>
      !identical(current, old.current) || !identical(previous, old.previous);
}
