// Goldens for every frost component: default, pressed, focused, disabled
// and fallback (high contrast) states (spec §8).
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:jellume/ui/design/continue_card.dart';
import 'package:jellume/ui/design/episode_tile.dart';
import 'package:jellume/ui/design/frost.dart';
import 'package:jellume/ui/design/frost_button.dart';
import 'package:jellume/ui/design/frost_chip.dart';
import 'package:jellume/ui/design/frost_list.dart';
import 'package:jellume/ui/design/frost_search.dart';
import 'package:jellume/ui/design/frost_segmented.dart';
import 'package:jellume/ui/design/frost_sheet.dart';
import 'package:jellume/ui/design/frost_tab_bar.dart';
import 'package:jellume/ui/design/hero_carousel.dart';
import 'package:jellume/ui/design/icons.dart';
import 'package:jellume/ui/design/poster_card.dart';
import 'package:jellume/ui/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

import 'frost_test_support.dart';

void main() {
  ImageProvider? artwork;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  Future<void> loadArtwork(WidgetTester tester) async {
    if (artwork != null) return;
    final bytes = await tester.runAsync(() async {
      final image = await syntheticPoster(seed: 1);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data!.buffer.asUint8List();
    });
    artwork = MemoryImage(bytes!);
  }

  /// Decodes [artwork] for real so Image widgets paint it in goldens.
  Future<void> precache(WidgetTester tester) async {
    final element = tester.element(find.byType(Stack).first);
    await tester.runAsync(() => precacheImage(artwork!, element));
    await tester.pumpAndSettle();
  }

  Future<void> golden(
    WidgetTester tester,
    String name, {
    required StateBuilder build,
    required double rowHeight,
    double width = 360,
    Future<void> Function(WidgetTester, Finder)? focus,
    bool images = false,
  }) async {
    if (images) await loadArtwork(tester);
    final gesture = await pumpStateSheet(
      tester,
      build: build,
      rowHeight: rowHeight,
      width: width,
      focus: focus,
    );
    if (images) await precache(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
    await gesture?.up();
    await tester.pumpAndSettle();
  }

  testWidgets('FrostSurface tiers and render paths', (tester) async {
    await prepareFrost(tester);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 520);
    addTearDown(tester.view.reset);
    Widget row(FrostRenderTier tier, FrostMode mode, {bool contrast = false}) {
      Widget cells = Row(
        children: [
          for (final t in FrostTier.values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: SizedBox(
                  height: 72,
                  child: FrostRenderScope(
                    tier: tier,
                    child: FrostSurface(
                      tier: t,
                      mode: mode,
                      child: const Center(child: FrostIcon(FrostGlyph.play)),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
      if (contrast) {
        final inner = cells;
        cells = Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(highContrast: true),
            child: inner,
          ),
        );
      }
      return cells;
    }

    await tester.pumpWidget(
      frostHost(
        Column(
          children: [
            row(FrostRenderTier.standard, FrostMode.live),
            row(FrostRenderTier.standard, FrostMode.ambient),
            row(FrostRenderTier.standard, FrostMode.tint),
            row(FrostRenderTier.lite, FrostMode.live),
            row(FrostRenderTier.standard, FrostMode.live, contrast: true),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/frost_surface.png'),
    );
  });

  testWidgets('FrostButton.primary states', (tester) async {
    await golden(
      tester,
      'frost_button_primary',
      rowHeight: 52,
      build: (enabled) => FrostButton.primary(
        label: 'Play',
        icon: FrostGlyph.play,
        onPressed: enabled ? () {} : null,
      ),
    );
  });

  testWidgets('FrostButton.pill states', (tester) async {
    await golden(
      tester,
      'frost_button_pill',
      rowHeight: 44,
      build: (enabled) => FrostButton.pill(
        label: 'Quick',
        icon: FrostGlyph.qrCode,
        onPressed: enabled ? () {} : null,
      ),
    );
  });

  testWidgets('FrostButton.circle states', (tester) async {
    await golden(
      tester,
      'frost_button_circle',
      rowHeight: 56,
      build: (enabled) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FrostButton.circle(
            icon: FrostGlyph.heart,
            semanticLabel: 'Favorite',
            onPressed: enabled ? () {} : null,
          ),
          const SizedBox(width: 16),
          FrostButton.circle(
            icon: FrostGlyph.pause,
            semanticLabel: 'Pause',
            tier: FrostTier.heavy,
            size: 56,
            onPressed: enabled ? () {} : null,
          ),
        ],
      ),
    );
  });

  testWidgets('FrostTabBar states', (tester) async {
    await golden(
      tester,
      'frost_tab_bar',
      rowHeight: FrostSizes.tabBarHeight,
      build: (enabled) => FrostTabBar(
        items: const [
          FrostTabItem(icon: FrostGlyph.home, label: 'Home'),
          FrostTabItem(icon: FrostGlyph.library, label: 'Library'),
          FrostTabItem(icon: FrostGlyph.search, label: 'Search'),
          FrostTabItem(icon: FrostGlyph.profile, label: 'Me'),
        ],
        currentIndex: enabled ? 0 : 2,
        onChanged: (_) {},
      ),
    );
  });

  testWidgets('FrostSegmented states', (tester) async {
    await golden(
      tester,
      'frost_segmented',
      rowHeight: 40,
      build: (enabled) => FrostSegmented<int>(
        segments: const [
          FrostSegment(value: 0, label: 'S1'),
          FrostSegment(value: 1, label: 'S2'),
          FrostSegment(value: 2, label: 'S3'),
        ],
        selected: 1,
        onChanged: enabled ? (_) {} : null,
      ),
    );
  });

  testWidgets('FrostChip states', (tester) async {
    await golden(
      tester,
      'frost_chip',
      rowHeight: FrostSizes.chipHeight,
      build: (enabled) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FrostChip(
            label: 'All',
            count: 12,
            selected: true,
            onTap: enabled ? () {} : null,
          ),
          const SizedBox(width: 8),
          FrostChip(
            label: 'New',
            icon: FrostGlyph.clock,
            onTap: enabled ? () {} : null,
          ),
          const SizedBox(width: 8),
          const FrostChip.tag(label: '4K'),
        ],
      ),
    );
  });

  testWidgets('FrostListGroup states', (tester) async {
    await golden(
      tester,
      'frost_list',
      rowHeight: 113,
      build: (enabled) => FrostListGroup(
        children: [
          FrostListItem(
            icon: FrostGlyph.speed,
            title: 'Quality',
            value: 'Auto',
            onTap: enabled ? () {} : null,
          ),
          FrostListItem.toggle(
            icon: FrostGlyph.forward,
            title: 'Skip',
            toggled: true,
            onToggle: enabled ? (_) {} : null,
          ),
        ],
      ),
    );
  });

  testWidgets('FrostSheet states', (tester) async {
    await golden(
      tester,
      'frost_sheet',
      rowHeight: 150,
      build: (enabled) => SizedBox(
        height: 150,
        child: FrostSheet(
          title: 'Subtitles',
          child: FrostListGroup(
            children: [
              FrostListItem(title: 'Off', onTap: enabled ? () {} : null),
            ],
          ),
        ),
      ),
      focus: (tester, cell) async {
        final close = find
            .descendant(of: cell, matching: find.byType(GestureDetector))
            .first;
        Focus.of(tester.element(close)).requestFocus();
      },
    );
  });

  testWidgets('FrostSearchField states', (tester) async {
    await golden(
      tester,
      'frost_search',
      rowHeight: FrostSizes.searchHeight,
      build: (enabled) => FrostSearchField(
        controller: TextEditingController(text: 'Star'),
        enabled: enabled,
        hintText: 'Search',
      ),
      focus: (tester, cell) async {
        final field = find.descendant(
          of: cell,
          matching: find.byType(EditableText),
        );
        tester.widget<EditableText>(field).focusNode.requestFocus();
      },
    );
  });

  testWidgets('PosterCard states', (tester) async {
    await golden(
      tester,
      'poster_card',
      rowHeight: 216,
      images: true,
      build: (enabled) => SizedBox(
        width: 112,
        child: PosterCard(
          image: artwork,
          title: 'Title',
          subtitle: '2026',
          rating: '8.6',
          watched: true,
          onTap: enabled ? () {} : null,
        ),
      ),
    );
  });

  testWidgets('ContinueCard states', (tester) async {
    await golden(
      tester,
      'continue_card',
      rowHeight: 190,
      images: true,
      build: (enabled) => ContinueCard(
        image: artwork,
        title: 'Title',
        subtitle: '24:10',
        progress: .42,
        onTap: enabled ? () {} : null,
        onPlay: enabled ? () {} : null,
      ),
    );
  });

  testWidgets('EpisodeTile states', (tester) async {
    await golden(
      tester,
      'episode_tile',
      rowHeight: 96,
      images: true,
      build: (enabled) => EpisodeTile(
        image: artwork,
        title: 'Episode 3',
        meta: '48:12',
        overview: 'Overview',
        progress: .6,
        current: true,
        onTap: enabled ? () {} : null,
      ),
    );
  });

  testWidgets('HeroCarousel states', (tester) async {
    await golden(
      tester,
      'hero_carousel',
      rowHeight: 300,
      images: true,
      build: (enabled) => HeroCarousel(
        height: 300,
        autoplay: false,
        addLabel: 'Add',
        infoLabel: 'Info',
        items: [
          for (var i = 0; i < 3; i++)
            HeroCarouselItem(
              id: 'hero-$i',
              image: artwork,
              title: 'Title $i',
              meta: '2026',
              badges: const ['4K', 'HDR10'],
              primaryLabel: 'Resume',
              onPrimary: enabled ? () {} : null,
              onAdd: enabled ? () {} : null,
              onInfo: enabled ? () {} : null,
            ),
        ],
      ),
      focus: (tester, cell) async {
        final primary = find
            .descendant(of: cell, matching: find.byType(FrostButton))
            .first;
        final detector = find
            .descendant(of: primary, matching: find.byType(GestureDetector))
            .first;
        Focus.of(tester.element(detector)).requestFocus();
      },
    );
  });

  testWidgets('FrostIcon glyph sheet', (tester) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(720, 360);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: FrostColors.bgBase,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final glyph in FrostGlyph.values)
                  FrostIcon(glyph, color: FrostColors.textPrimary),
              ],
            ),
          ),
        ),
      ),
    );
    await expectLater(
      find.byType(Wrap),
      matchesGoldenFile('goldens/frost_icons.png'),
    );
  });
}
