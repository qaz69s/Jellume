// Line icons for the frost design language (spec §3.6).
//
// Drawn on a 24-unit grid: 1.9 dp stroke at the 22 dp default size, round
// caps and joins. Play, pause, previous and next are filled.
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'tokens.dart';

enum FrostGlyph {
  home,
  library,
  search,
  profile,
  back,
  chevronRight,
  chevronDown,
  close,
  plus,
  check,
  info,
  more,
  heart,
  download,
  subtitles,
  danmaku,
  settings,
  filter,
  sort,
  cast,
  clock,
  server,
  lock,
  refresh,
  qrCode,
  fullscreen,
  episodes,
  speed,
  rewind,
  forward,
  star,
  play,
  pause,
  previous,
  next,
  fullscreenExit,
  pictureInPicture,
  danmakuOff,
  aspectRatio,
  audio,
  quality,
  camera,
  bookmark,
  stopCircle,
}

/// Filled glyphs (spec: 播放、暂停、上下集用实心).
const _filled = {
  FrostGlyph.play,
  FrostGlyph.pause,
  FrostGlyph.previous,
  FrostGlyph.next,
  FrostGlyph.star,
};

class FrostIcon extends StatelessWidget {
  final FrostGlyph glyph;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  const FrostIcon(
    this.glyph, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final size = this.size ?? FrostSizes.icon;
    final color = this.color ?? theme.color ?? FrostColors.textPrimary;
    Widget icon = SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: FrostGlyphPainter(
          glyph,
          color: color.withValues(alpha: color.a * (theme.opacity ?? 1)),
          shadows: theme.shadows,
        ),
      ),
    );
    if (semanticLabel != null) {
      icon = Semantics(label: semanticLabel, image: true, child: icon);
    } else {
      icon = ExcludeSemantics(child: icon);
    }
    return icon;
  }
}

class FrostGlyphPainter extends CustomPainter {
  final FrostGlyph glyph;
  final Color color;
  final List<Shadow>? shadows;

  const FrostGlyphPainter(this.glyph, {required this.color, this.shadows});

  /// Grid-unit stroke so the line is 1.9 dp at 22 dp.
  static const _stroke = FrostSizes.iconStroke * 24 / FrostSizes.icon;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 24;
    canvas.save();
    canvas.translate(
      (size.width - 24 * scale) / 2,
      (size.height - 24 * scale) / 2,
    );
    canvas.scale(scale);
    final (stroke, fill) = _glyph(glyph);
    for (final shadow in shadows ?? const <Shadow>[]) {
      final paint = Paint()
        ..color = shadow.color
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          shadow.blurSigma / scale,
        );
      canvas.save();
      canvas.translate(shadow.offset.dx / scale, shadow.offset.dy / scale);
      canvas.drawPath(
        stroke,
        Paint()
          ..color = shadow.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = _stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = paint.maskFilter,
      );
      canvas.drawPath(fill, paint);
      canvas.restore();
    }
    canvas.drawPath(
      stroke,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true,
    );
    // Filled shapes get a matching rounded edge.
    canvas.drawPath(
      fill,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
    if (_filled.contains(glyph)) {
      canvas.drawPath(
        fill,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeJoin = StrokeJoin.round,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(FrostGlyphPainter old) =>
      glyph != old.glyph || color != old.color || shadows != old.shadows;
}

Path _rrect(double l, double t, double w, double h, double r) =>
    Path()..addRRect(RRect.fromLTRBR(l, t, l + w, t + h, Radius.circular(r)));

Path _dot(double x, double y, double r) =>
    Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));

Path _circle(double x, double y, double r) => _dot(x, y, r);

Path _arcArrow({required bool clockwise}) {
  // A 300° arc with an arrow head at its start, as in seek ±10 s.
  const c = Offset(12, 12.5), r = 7.5;
  final path = Path();
  final start = clockwise ? -math.pi / 2 : -math.pi / 2;
  final sweep = clockwise ? math.pi * 1.55 : -math.pi * 1.55;
  path.addArc(Rect.fromCircle(center: c, radius: r), start, sweep);
  final tip = Offset(c.dx, c.dy - r);
  final dir = clockwise ? -1.0 : 1.0;
  path
    ..moveTo(tip.dx + dir * 3.2, tip.dy - 2.6)
    ..lineTo(tip.dx, tip.dy)
    ..lineTo(tip.dx + dir * 3.2, tip.dy + 2.6);
  return path;
}

Path _gear() {
  final path = Path();
  const c = Offset(12, 12);
  const teeth = 8;
  for (var i = 0; i < teeth * 4; i++) {
    final angle = i * math.pi * 2 / (teeth * 4) - math.pi / 2;
    final outer = (i % 4 == 1 || i % 4 == 2);
    final radius = outer ? 9.0 : 7.0;
    final p = c + Offset(math.cos(angle), math.sin(angle)) * radius;
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  path.close();
  path.addPath(_circle(12, 12, 3), Offset.zero);
  return path;
}

Path _star() {
  final path = Path();
  const c = Offset(12, 12.6);
  for (var i = 0; i < 10; i++) {
    final angle = -math.pi / 2 + i * math.pi / 5;
    final r = i.isEven ? 8.6 : 3.8;
    final p = c + Offset(math.cos(angle), math.sin(angle)) * r;
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

/// Returns (stroked path, filled path).
(Path, Path) _glyph(FrostGlyph glyph) {
  final empty = Path();
  switch (glyph) {
    case FrostGlyph.home:
      return (
        Path()
          ..moveTo(4.5, 10.5)
          ..lineTo(12, 4.2)
          ..lineTo(19.5, 10.5)
          ..moveTo(6.2, 9.2)
          ..lineTo(6.2, 19.5)
          ..lineTo(17.8, 19.5)
          ..lineTo(17.8, 9.2)
          ..moveTo(10, 19.5)
          ..lineTo(10, 14.5)
          ..lineTo(14, 14.5)
          ..lineTo(14, 19.5),
        empty,
      );
    case FrostGlyph.library:
      return (
        Path()
          ..addPath(_rrect(4, 4, 7, 7, 2), Offset.zero)
          ..addPath(_rrect(13, 4, 7, 7, 2), Offset.zero)
          ..addPath(_rrect(4, 13, 7, 7, 2), Offset.zero)
          ..addPath(_rrect(13, 13, 7, 7, 2), Offset.zero),
        empty,
      );
    case FrostGlyph.search:
      return (
        _circle(10.8, 10.8, 6.3)
          ..moveTo(15.6, 15.6)
          ..lineTo(20, 20),
        empty,
      );
    case FrostGlyph.profile:
      return (
        _circle(12, 8, 3.8)
          ..moveTo(4.8, 20)
          ..cubicTo(4.8, 16, 8, 13.6, 12, 13.6)
          ..cubicTo(16, 13.6, 19.2, 16, 19.2, 20),
        empty,
      );
    case FrostGlyph.back:
      return (
        Path()
          ..moveTo(15, 5)
          ..lineTo(8, 12)
          ..lineTo(15, 19),
        empty,
      );
    case FrostGlyph.chevronRight:
      return (
        Path()
          ..moveTo(9.5, 5.5)
          ..lineTo(16, 12)
          ..lineTo(9.5, 18.5),
        empty,
      );
    case FrostGlyph.chevronDown:
      return (
        Path()
          ..moveTo(6, 9.5)
          ..lineTo(12, 15.5)
          ..lineTo(18, 9.5),
        empty,
      );
    case FrostGlyph.close:
      return (
        Path()
          ..moveTo(6, 6)
          ..lineTo(18, 18)
          ..moveTo(18, 6)
          ..lineTo(6, 18),
        empty,
      );
    case FrostGlyph.plus:
      return (
        Path()
          ..moveTo(12, 5)
          ..lineTo(12, 19)
          ..moveTo(5, 12)
          ..lineTo(19, 12),
        empty,
      );
    case FrostGlyph.check:
      return (
        Path()
          ..moveTo(5, 12.5)
          ..lineTo(10, 17.5)
          ..lineTo(19, 7),
        empty,
      );
    case FrostGlyph.info:
      return (
        _circle(12, 12, 9)
          ..moveTo(12, 11)
          ..lineTo(12, 16.5),
        _dot(12, 7.8, 1.2),
      );
    case FrostGlyph.more:
      return (
        empty,
        Path()
          ..addPath(_dot(5.5, 12, 1.7), Offset.zero)
          ..addPath(_dot(12, 12, 1.7), Offset.zero)
          ..addPath(_dot(18.5, 12, 1.7), Offset.zero),
      );
    case FrostGlyph.heart:
      return (
        Path()
          ..moveTo(12, 19.5)
          ..cubicTo(5.5, 15.4, 3.5, 12.4, 3.5, 9.3)
          ..cubicTo(3.5, 6.8, 5.4, 4.8, 7.8, 4.8)
          ..cubicTo(9.6, 4.8, 11.1, 5.8, 12, 7.3)
          ..cubicTo(12.9, 5.8, 14.4, 4.8, 16.2, 4.8)
          ..cubicTo(18.6, 4.8, 20.5, 6.8, 20.5, 9.3)
          ..cubicTo(20.5, 12.4, 18.5, 15.4, 12, 19.5)
          ..close(),
        empty,
      );
    case FrostGlyph.download:
      return (
        Path()
          ..moveTo(12, 4)
          ..lineTo(12, 15)
          ..moveTo(7, 10.5)
          ..lineTo(12, 15.5)
          ..lineTo(17, 10.5)
          ..moveTo(5, 19.5)
          ..lineTo(19, 19.5),
        empty,
      );
    case FrostGlyph.subtitles:
      return (
        _rrect(3, 5, 18, 14, 3.2)
          ..moveTo(7, 12.5)
          ..lineTo(10, 12.5)
          ..moveTo(12.5, 12.5)
          ..lineTo(17, 12.5)
          ..moveTo(7, 15.5)
          ..lineTo(14, 15.5),
        empty,
      );
    case FrostGlyph.danmaku:
      return (
        _rrect(3, 4.5, 18, 13, 3.2)
          ..moveTo(8, 17.5)
          ..lineTo(7.5, 20.5)
          ..lineTo(11.5, 17.5)
          ..moveTo(7.5, 9)
          ..lineTo(16.5, 9)
          ..moveTo(7.5, 13)
          ..lineTo(13, 13),
        empty,
      );
    case FrostGlyph.settings:
      return (_gear(), empty);
    case FrostGlyph.filter:
      return (
        Path()
          ..moveTo(4, 7)
          ..lineTo(7, 7)
          ..moveTo(11.4, 7)
          ..lineTo(20, 7)
          ..addPath(_circle(9.2, 7, 2.2), Offset.zero)
          ..moveTo(4, 17)
          ..lineTo(12.6, 17)
          ..moveTo(17, 17)
          ..lineTo(20, 17)
          ..addPath(_circle(14.8, 17, 2.2), Offset.zero),
        empty,
      );
    case FrostGlyph.sort:
      return (
        Path()
          ..moveTo(7.5, 5)
          ..lineTo(7.5, 19)
          ..moveTo(4.5, 8)
          ..lineTo(7.5, 5)
          ..lineTo(10.5, 8)
          ..moveTo(16.5, 19)
          ..lineTo(16.5, 5)
          ..moveTo(13.5, 16)
          ..lineTo(16.5, 19)
          ..lineTo(19.5, 16),
        empty,
      );
    case FrostGlyph.cast:
      return (
        Path()
          ..moveTo(3.5, 9)
          ..lineTo(3.5, 6.5)
          ..arcToPoint(const Offset(5.5, 4.5), radius: const Radius.circular(2))
          ..lineTo(18.5, 4.5)
          ..arcToPoint(
            const Offset(20.5, 6.5),
            radius: const Radius.circular(2),
          )
          ..lineTo(20.5, 17.5)
          ..arcToPoint(
            const Offset(18.5, 19.5),
            radius: const Radius.circular(2),
          )
          ..lineTo(14, 19.5)
          ..moveTo(3.5, 12.5)
          ..arcToPoint(
            const Offset(10.5, 19.5),
            radius: const Radius.circular(7),
          )
          ..moveTo(3.5, 16)
          ..arcToPoint(
            const Offset(7, 19.5),
            radius: const Radius.circular(3.5),
          ),
        _dot(3.9, 19.2, 1),
      );
    case FrostGlyph.clock:
      return (
        _circle(12, 12, 8.8)
          ..moveTo(12, 7.5)
          ..lineTo(12, 12)
          ..lineTo(15, 14),
        empty,
      );
    case FrostGlyph.server:
      return (
        Path()
          ..addPath(_rrect(4, 4, 16, 7, 2.2), Offset.zero)
          ..addPath(_rrect(4, 13, 16, 7, 2.2), Offset.zero),
        Path()
          ..addPath(_dot(8, 7.5, 1), Offset.zero)
          ..addPath(_dot(8, 16.5, 1), Offset.zero),
      );
    case FrostGlyph.lock:
      return (
        _rrect(5, 10.5, 14, 9.5, 2.6)
          ..moveTo(8.2, 10.5)
          ..lineTo(8.2, 8)
          ..arcToPoint(
            const Offset(15.8, 8),
            radius: const Radius.circular(3.8),
          )
          ..lineTo(15.8, 10.5),
        empty,
      );
    case FrostGlyph.refresh:
      const c = Offset(12, 12);
      final rect = Rect.fromCircle(center: c, radius: 7.5);
      return (
        Path()
          ..addArc(rect, math.pi * 1.1, math.pi * .8)
          ..addArc(rect, math.pi * .1, math.pi * .8)
          ..moveTo(18.6, 4.6)
          ..lineTo(18.9, 8.4)
          ..lineTo(15.1, 8.1)
          ..moveTo(5.4, 19.4)
          ..lineTo(5.1, 15.6)
          ..lineTo(8.9, 15.9),
        empty,
      );
    case FrostGlyph.qrCode:
      return (
        Path()
          ..addPath(_rrect(4, 4, 6.5, 6.5, 1.6), Offset.zero)
          ..addPath(_rrect(13.5, 4, 6.5, 6.5, 1.6), Offset.zero)
          ..addPath(_rrect(4, 13.5, 6.5, 6.5, 1.6), Offset.zero)
          ..moveTo(13.5, 13.5)
          ..lineTo(16, 13.5)
          ..moveTo(19.5, 13.5)
          ..lineTo(20, 13.5)
          ..lineTo(20, 16.5)
          ..moveTo(13.5, 17)
          ..lineTo(13.5, 20)
          ..lineTo(16.5, 20)
          ..moveTo(20, 20)
          ..lineTo(19.5, 20),
        empty,
      );
    case FrostGlyph.fullscreenExit:
      return (
        Path()
          ..moveTo(4, 9)
          ..lineTo(9, 9)
          ..lineTo(9, 4)
          ..moveTo(15, 4)
          ..lineTo(15, 9)
          ..lineTo(20, 9)
          ..moveTo(20, 15)
          ..lineTo(15, 15)
          ..lineTo(15, 20)
          ..moveTo(9, 20)
          ..lineTo(9, 15)
          ..lineTo(4, 15),
        empty,
      );
    case FrostGlyph.pictureInPicture:
      return (
        Path()
          ..moveTo(20.5, 11)
          ..lineTo(20.5, 7)
          ..arcToPoint(
            const Offset(18, 4.5),
            radius: const Radius.circular(2.5),
            clockwise: false,
          )
          ..lineTo(6, 4.5)
          ..arcToPoint(
            const Offset(3.5, 7),
            radius: const Radius.circular(2.5),
            clockwise: false,
          )
          ..lineTo(3.5, 17)
          ..arcToPoint(
            const Offset(6, 19.5),
            radius: const Radius.circular(2.5),
            clockwise: false,
          )
          ..lineTo(10, 19.5),
        _rrect(12.5, 13, 9, 7, 1.6),
      );
    case FrostGlyph.danmakuOff:
      return (
        _rrect(3, 4.5, 18, 13, 3.2)
          ..moveTo(8, 17.5)
          ..lineTo(7.5, 20.5)
          ..lineTo(11.5, 17.5)
          ..moveTo(4, 3.5)
          ..lineTo(20, 19.5),
        empty,
      );
    case FrostGlyph.aspectRatio:
      return (
        _rrect(3, 5, 18, 14, 3)
          ..moveTo(7, 11)
          ..lineTo(7, 9)
          ..lineTo(9.5, 9)
          ..moveTo(17, 13)
          ..lineTo(17, 15)
          ..lineTo(14.5, 15),
        empty,
      );
    case FrostGlyph.audio:
      return (
        Path()
          ..moveTo(4, 9.5)
          ..lineTo(7.5, 9.5)
          ..lineTo(12, 5.5)
          ..lineTo(12, 18.5)
          ..lineTo(7.5, 14.5)
          ..lineTo(4, 14.5)
          ..close()
          ..addArc(
            Rect.fromCircle(center: const Offset(12.5, 12), radius: 4),
            -math.pi / 3,
            math.pi * 2 / 3,
          )
          ..addArc(
            Rect.fromCircle(center: const Offset(12.5, 12), radius: 7.5),
            -math.pi / 3,
            math.pi * 2 / 3,
          ),
        empty,
      );
    case FrostGlyph.quality:
      return (
        _rrect(3, 5, 18, 14, 3)
          ..moveTo(7.5, 9)
          ..lineTo(7.5, 15)
          ..moveTo(7.5, 12)
          ..lineTo(10.5, 12)
          ..moveTo(10.5, 9)
          ..lineTo(10.5, 15)
          ..moveTo(13.5, 9)
          ..lineTo(13.5, 15)
          ..lineTo(15, 15)
          ..arcToPoint(const Offset(15, 9), radius: const Radius.circular(3))
          ..close(),
        empty,
      );
    case FrostGlyph.camera:
      return (
        Path()
          ..moveTo(3.5, 9)
          ..arcToPoint(const Offset(5.5, 7), radius: const Radius.circular(2))
          ..lineTo(8, 7)
          ..lineTo(9.5, 4.8)
          ..lineTo(14.5, 4.8)
          ..lineTo(16, 7)
          ..lineTo(18.5, 7)
          ..arcToPoint(const Offset(20.5, 9), radius: const Radius.circular(2))
          ..lineTo(20.5, 17.5)
          ..arcToPoint(
            const Offset(18.5, 19.5),
            radius: const Radius.circular(2),
          )
          ..lineTo(5.5, 19.5)
          ..arcToPoint(
            const Offset(3.5, 17.5),
            radius: const Radius.circular(2),
          )
          ..close()
          ..addPath(_circle(12, 13, 3.6), Offset.zero),
        empty,
      );
    case FrostGlyph.bookmark:
      return (
        Path()
          ..moveTo(6.5, 4)
          ..lineTo(17.5, 4)
          ..lineTo(17.5, 20)
          ..lineTo(12, 15.8)
          ..lineTo(6.5, 20)
          ..close(),
        empty,
      );
    case FrostGlyph.stopCircle:
      return (_circle(12, 12, 9), _rrect(8.8, 8.8, 6.4, 6.4, 1.2));
    case FrostGlyph.fullscreen:
      return (
        Path()
          ..moveTo(4, 9)
          ..lineTo(4, 4)
          ..lineTo(9, 4)
          ..moveTo(15, 4)
          ..lineTo(20, 4)
          ..lineTo(20, 9)
          ..moveTo(20, 15)
          ..lineTo(20, 20)
          ..lineTo(15, 20)
          ..moveTo(9, 20)
          ..lineTo(4, 20)
          ..lineTo(4, 15),
        empty,
      );
    case FrostGlyph.episodes:
      return (
        Path()
          ..moveTo(8.5, 6)
          ..lineTo(20, 6)
          ..moveTo(8.5, 12)
          ..lineTo(20, 12)
          ..moveTo(8.5, 18)
          ..lineTo(20, 18),
        Path()
          ..addPath(_dot(4.6, 6, 1.3), Offset.zero)
          ..addPath(_dot(4.6, 12, 1.3), Offset.zero)
          ..addPath(_dot(4.6, 18, 1.3), Offset.zero),
      );
    case FrostGlyph.speed:
      return (
        Path()
          ..addArc(
            Rect.fromCircle(center: const Offset(12, 14.5), radius: 8.5),
            math.pi,
            math.pi,
          )
          ..moveTo(12, 14.5)
          ..lineTo(16, 9.5),
        _dot(12, 14.5, 1.4),
      );
    case FrostGlyph.rewind:
      return (_arcArrow(clockwise: false), empty);
    case FrostGlyph.forward:
      return (_arcArrow(clockwise: true), empty);
    case FrostGlyph.star:
      return (empty, _star());
    case FrostGlyph.play:
      return (
        empty,
        Path()
          ..moveTo(8, 5.2)
          ..lineTo(19, 12)
          ..lineTo(8, 18.8)
          ..close(),
      );
    case FrostGlyph.pause:
      return (
        empty,
        Path()
          ..addPath(_rrect(6.5, 5, 3.8, 14, 1.3), Offset.zero)
          ..addPath(_rrect(13.7, 5, 3.8, 14, 1.3), Offset.zero),
      );
    case FrostGlyph.previous:
      return (
        empty,
        Path()
          ..addPath(_rrect(5, 5.5, 2.6, 13, 1.1), Offset.zero)
          ..moveTo(19, 6)
          ..lineTo(9.6, 12)
          ..lineTo(19, 18)
          ..close(),
      );
    case FrostGlyph.next:
      return (
        empty,
        Path()
          ..addPath(_rrect(16.4, 5.5, 2.6, 13, 1.1), Offset.zero)
          ..moveTo(5, 6)
          ..lineTo(14.4, 12)
          ..lineTo(5, 18)
          ..close(),
      );
  }
}
