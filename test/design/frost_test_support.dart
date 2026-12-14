import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:jellume/ui/design/ambient.dart';
import 'package:jellume/ui/design/frost.dart';
import 'package:jellume/ui/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

const goldenAmbientId = 'golden-ambient';

/// A colourful synthetic poster so blur and tint are visible in goldens.
Future<ui.Image> syntheticPoster({int seed = 0}) async {
  const size = Size(120, 180);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final rect = Offset.zero & size;
  final palettes = [
    [const Color(0xFF5B2A86), const Color(0xFF1B3A8C), const Color(0xFFE07BB5)],
    [const Color(0xFF1F6B4A), const Color(0xFF7DBE5A), const Color(0xFFF2D27A)],
  ];
  canvas.drawRect(
    rect,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: palettes[seed % palettes.length],
      ).createShader(rect),
  );
  canvas.drawCircle(
    const Offset(84, 54),
    30,
    Paint()..color = const Color(0xCCFFE29A),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(120, 180);
  picture.dispose();
  return image;
}

/// Prepares deterministic grain and one cached ambient bitmap.
Future<void> prepareFrost(WidgetTester tester) async {
  await tester.runAsync(() async {
    await FrostAssets.ensureGrain();
    if (!AmbientCache.instance.contains(goldenAmbientId)) {
      final poster = await syntheticPoster();
      await AmbientCache.instance.render(goldenAmbientId, poster);
      poster.dispose();
    }
  });
}

/// Bright stripes behind the components so live blur is visible.
class GoldenBackdropPattern extends StatelessWidget {
  const GoldenBackdropPattern({super.key});

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _Stripes());
}

class _Stripes extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const colors = [Color(0x99FF8A65), Color(0x994FC3F7), Color(0x99FFF176)];
    for (var x = -size.height, i = 0; x < size.width; x += 28, i++) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        Paint()
          ..color = colors[i % colors.length]
          ..strokeWidth = 9,
      );
    }
  }

  @override
  bool shouldRepaint(_Stripes oldDelegate) => false;
}

/// Hosts [child] on the ambient backdrop with the given render tier.
Widget frostHost(
  Widget child, {
  FrostRenderTier tier = FrostRenderTier.standard,
  bool pattern = true,
  bool disableAnimations = false,
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: ThemeData(brightness: Brightness.dark, useMaterial3: true),
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(disableAnimations: disableAnimations),
      child: FrostRenderScope(
        tier: tier,
        child: Material(
          type: MaterialType.transparency,
          child: DefaultTextStyle(
            style: FrostType.bodyLarge.copyWith(color: FrostColors.textPrimary),
            child: AmbientBackdrop(
              itemId: goldenAmbientId,
              poster: null,
              child: Stack(
                fit: StackFit.expand,
                children: [if (pattern) const GoldenBackdropPattern(), child],
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

/// The five states every component golden covers.
enum GoldenState { normal, pressed, focused, disabled, fallback }

typedef StateBuilder = Widget Function(bool enabled);

/// Lays out [build] once per [GoldenState], applies press and focus, and
/// returns the gesture holding the pressed cell (release it after matching).
Future<TestGesture?> pumpStateSheet(
  WidgetTester tester, {
  required StateBuilder build,
  required double rowHeight,
  double width = 360,
  Future<void> Function(WidgetTester, Finder cell)? focus,
  FrostRenderTier tier = FrostRenderTier.standard,
}) async {
  await prepareFrost(tester);
  const pad = 12.0;
  final height = (rowHeight + pad * 2) * GoldenState.values.length;
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
  addTearDown(tester.view.reset);
  FocusManager.instance.highlightStrategy =
      FocusHighlightStrategy.alwaysTraditional;
  addTearDown(
    () => FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.automatic,
  );

  Widget cell(GoldenState state) {
    Widget child = build(state != GoldenState.disabled);
    if (state == GoldenState.fallback) {
      child = Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(highContrast: true),
          child: build(true),
        ),
      );
    }
    return SizedBox(
      height: rowHeight + pad * 2,
      child: Padding(
        padding: const EdgeInsets.all(pad),
        child: Center(
          child: KeyedSubtree(key: ValueKey(state), child: child),
        ),
      ),
    );
  }

  await tester.pumpWidget(
    frostHost(
      Column(children: [for (final state in GoldenState.values) cell(state)]),
      tier: tier,
    ),
  );
  await tester.pumpAndSettle();

  final focusCell = find.byKey(const ValueKey(GoldenState.focused));
  if (focus != null) {
    await focus(tester, focusCell);
  } else {
    final pressable = find
        .descendant(
          of: focusCell,
          matching: find.byType(FocusableActionDetector),
        )
        .first;
    final detector = find
        .descendant(of: pressable, matching: find.byType(GestureDetector))
        .first;
    Focus.of(tester.element(detector)).requestFocus();
  }
  await tester.pumpAndSettle();

  final pressCell = find.byKey(const ValueKey(GoldenState.pressed));
  final gesture = await tester.startGesture(tester.getCenter(pressCell));
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 300));
  return gesture;
}
