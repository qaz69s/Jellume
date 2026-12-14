import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jellume/ui/design/ambient.dart';
import 'package:jellume/ui/design/frost.dart';
import 'package:jellume/ui/design/frost_button.dart';
import 'package:jellume/ui/design/frost_demo_page.dart';
import 'package:jellume/ui/design/frost_search.dart';
import 'package:jellume/ui/design/frost_sheet.dart';
import 'package:jellume/ui/design/frost_tab_bar.dart';
import 'package:jellume/ui/design/hero_carousel.dart';
import 'package:jellume/ui/design/icons.dart';
import 'package:jellume/ui/design/motion.dart';
import 'package:jellume/ui/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

import 'frost_test_support.dart';

/// An image that never finishes loading.
class _PendingImage extends ImageProvider<_PendingImage> {
  const _PendingImage();
  @override
  Future<_PendingImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);
  @override
  ImageStreamCompleter loadImage(
    _PendingImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(Completer<ImageInfo>().future);
}

void main() {
  group('render tier', () {
    test('is decided from device capabilities', () {
      expect(
        FrostRenderScope.decide(television: false, shaderSupported: true),
        FrostRenderTier.high,
      );
      expect(
        FrostRenderScope.decide(television: false, shaderSupported: false),
        FrostRenderTier.standard,
      );
      for (final lite in [
        FrostRenderScope.decide(television: true, shaderSupported: true),
        FrostRenderScope.decide(
          television: false,
          lowMemory: true,
          shaderSupported: true,
        ),
        FrostRenderScope.decide(
          television: false,
          powerSave: true,
          shaderSupported: true,
        ),
        FrostRenderScope.decide(
          television: false,
          highContrast: true,
          shaderSupported: true,
        ),
      ]) {
        expect(lite, FrostRenderTier.lite);
      }
    });
  });

  test('tier tokens match the specification', () {
    expect(FrostMaterial.light.sigma, 30);
    expect(FrostMaterial.medium.sigma, 30);
    expect(FrostMaterial.heavy.sigma, 24);
    expect(FrostMaterial.light.borderAlpha, .24);
    expect(FrostMaterial.medium.borderAlpha, .28);
    expect(FrostMaterial.heavy.borderAlpha, .60);
    expect(FrostMaterial.light.grainOpacity, .07);
    expect(FrostMaterial.heavy.grainOpacity, .05);
    expect(FrostMaterial.light.gradient.map((c) => (c.a * 100).round()), [
      24,
      10,
      16,
    ]);
    expect(FrostMaterial.medium.gradient.map((c) => (c.a * 100).round()), [
      32,
      16,
      22,
    ]);
    expect(FrostMaterial.heavy.gradient.map((c) => (c.a * 100).round()), [
      55,
      30,
      42,
    ]);
    expect(FrostColors.bgBase, const Color(0xFF0A0E15));
    expect(FrostColors.fallbackSurface, const Color(0xFF202B3D));
    expect(FrostDurations.ambient, const Duration(milliseconds: 400));
  });

  testWidgets('ambient cache keeps at most 20 bitmaps within 8 MB', (
    tester,
  ) async {
    final cache = AmbientCache();
    await tester.runAsync(() async {
      final poster = await syntheticPoster();
      for (var i = 0; i < 25; i++) {
        await cache.render('item-$i', poster);
      }
      final bitmap = await renderAmbientBitmap(poster);
      expect(bitmap.width, FrostAmbient.posterWidth);
      expect(bitmap.height, 96);
      bitmap.dispose();
      poster.dispose();
    });
    expect(cache.length, FrostAmbient.cacheEntries);
    expect(cache.bytes, lessThanOrEqualTo(FrostAmbient.cacheBytes));
    expect(cache.contains('item-0'), isFalse);
    expect(cache.contains('item-24'), isTrue);
    // Reading an entry makes it most recently used.
    cache.peek('item-5')!.dispose();
    await tester.runAsync(() async {
      final poster = await syntheticPoster();
      await cache.render('item-25', poster);
      poster.dispose();
    });
    expect(cache.contains('item-5'), isTrue);
    expect(cache.contains('item-6'), isFalse);

    final tight = AmbientCache(maxBytes: 64 * 96 * 4 * 2);
    await tester.runAsync(() async {
      final poster = await syntheticPoster();
      for (var i = 0; i < 4; i++) {
        await tight.render('t-$i', poster);
      }
      poster.dispose();
    });
    expect(tight.length, 2);
    cache.clear();
    tight.clear();
  });

  testWidgets('ambient backdrop keeps the previous image until ready', (
    tester,
  ) async {
    await prepareFrost(tester);
    late AmbientScope scope;
    Widget host(String id, ImageProvider? poster) => Directionality(
      textDirection: TextDirection.ltr,
      child: AmbientBackdrop(
        itemId: id,
        poster: poster,
        child: Builder(
          builder: (context) {
            scope = AmbientScope.maybeOf(context)!;
            return const SizedBox.expand();
          },
        ),
      ),
    );
    await tester.pumpWidget(host(goldenAmbientId, null));
    final first = scope.image;
    expect(first, isNotNull);
    await tester.pumpWidget(host('not-cached', const _PendingImage()));
    await tester.pump(const Duration(seconds: 1));
    expect(identical(scope.image, first), isTrue);
  });

  test('search highlight splits every match', () {
    const highlight = TextStyle(color: FrostColors.accent);
    final spans = FrostHighlightText.spans('Star sea, star', 'star', highlight);
    expect(spans.map((s) => s.text), ['Star', ' sea, ', 'star']);
    expect(spans.first.style, highlight);
    expect(spans[1].style, isNull);
    expect(FrostHighlightText.spans('abc', ' ', highlight).single.text, 'abc');
  });

  testWidgets('buttons activate by tap and by remote select', (tester) async {
    var primary = 0, circle = 0;
    await tester.pumpWidget(
      frostHost(
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FrostButton.primary(
                label: 'Play',
                autofocus: true,
                onPressed: () => primary++,
              ),
              FrostButton.circle(
                icon: FrostGlyph.heart,
                semanticLabel: 'Favorite',
                onPressed: () => circle++,
              ),
              FrostButton.pill(label: 'Off', onPressed: null),
            ],
          ),
        ),
        pattern: false,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play'));
    expect(primary, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.select, platform: 'android');
    expect(primary, 2);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(circle, 1);
    // The disabled pill is skipped by traversal.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(circle, 2);
    expect(find.bySemanticsLabel('Favorite'), findsOneWidget);
  });

  testWidgets('focus scales to 1.08 and press to 0.96', (tester) async {
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      frostHost(
        Center(
          child: FrostButton.pill(
            label: 'Go',
            focusNode: node,
            onPressed: () {},
          ),
        ),
        pattern: false,
      ),
    );
    double scale() =>
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;
    expect(scale(), 1);
    node.requestFocus();
    await tester.pumpAndSettle();
    expect(scale(), FrostFocus.scale);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Go')),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(scale(), FrostPress.scale);
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('reduced motion removes movement but keeps fades', (
    tester,
  ) async {
    await tester.pumpWidget(
      frostHost(
        Center(
          child: FrostButton.pill(label: 'Go', onPressed: () {}),
        ),
        pattern: false,
        disableAnimations: true,
      ),
    );
    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).duration,
      Duration.zero,
    );
    final context = tester.element(find.text('Go'));
    expect(
      FrostMotion.fade(context, FrostMotionKind.ambient),
      FrostDurations.ambient,
    );
  });

  testWidgets('sheet is a bottom sheet in portrait and returns focus', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 800);
    addTearDown(tester.view.reset);
    final trigger = FocusNode();
    addTearDown(trigger.dispose);
    await tester.pumpWidget(
      frostHost(
        Builder(
          builder: (context) => Center(
            child: FrostButton.pill(
              label: 'Open',
              focusNode: trigger,
              onPressed: () => showFrostSheet<void>(
                context,
                title: 'Panel',
                builder: (_) => const SizedBox(height: 80),
              ),
            ),
          ),
        ),
        pattern: false,
      ),
    );
    trigger.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    final sheet = tester.getRect(find.byType(FrostSheet));
    expect(tester.getRect(find.text('Panel')).top, greaterThan(400));
    expect(sheet.width, greaterThan(360));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Panel'), findsNothing);
    expect(trigger.hasFocus, isTrue);
  });

  testWidgets('sheet becomes a 360 dp side panel in landscape', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 420);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      frostHost(
        Builder(
          builder: (context) => Center(
            child: FrostButton.pill(
              label: 'Open',
              onPressed: () => showFrostSheet<void>(
                context,
                title: 'Panel',
                builder: (_) => const SizedBox(height: 80),
              ),
            ),
          ),
        ),
        pattern: false,
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final surface = find.descendant(
      of: find.byType(FrostSheet),
      matching: find.byType(FrostSurface),
    );
    final rect = tester.getRect(surface.first);
    expect(rect.width, FrostSizes.sidePanelWidth);
    expect(rect.right, closeTo(900 - FrostSpacing.xs, .5));
  });

  testWidgets('tab bar switches by tap and drag', (tester) async {
    var index = 0;
    await tester.pumpWidget(
      frostHost(
        StatefulBuilder(
          builder: (context, setState) => Align(
            alignment: Alignment.bottomCenter,
            child: FrostTabBar.floating(
              context,
              FrostTabBar(
                items: const [
                  FrostTabItem(icon: FrostGlyph.home, label: 'A'),
                  FrostTabItem(icon: FrostGlyph.library, label: 'B'),
                  FrostTabItem(icon: FrostGlyph.search, label: 'C'),
                ],
                currentIndex: index,
                onChanged: (value) => setState(() => index = value),
              ),
            ),
          ),
        ),
        pattern: false,
      ),
    );
    await tester.tap(find.text('C'));
    await tester.pumpAndSettle();
    expect(index, 2);
    await tester.drag(find.text('C'), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(index, 0);
  });

  testWidgets('hero carousel advances every six seconds', (tester) async {
    final pages = <int>[];
    await tester.pumpWidget(
      frostHost(
        HeroCarousel(
          height: 300,
          addLabel: 'Add',
          infoLabel: 'Info',
          onPageChanged: pages.add,
          items: [
            for (var i = 0; i < 3; i++)
              HeroCarouselItem(
                id: '$i',
                image: null,
                title: 'T$i',
                primaryLabel: 'Play',
              ),
          ],
        ),
        pattern: false,
      ),
    );
    await tester.pump(const Duration(seconds: 5));
    expect(pages, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(pages, [1]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('component gallery renders', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 900);
    addTearDown(tester.view.reset);
    await prepareFrost(tester);
    await tester.pumpWidget(
      frostHost(
        const FrostComponentDemoPage(posters: [], autoplay: false),
        pattern: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FrostTabBar), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
