import 'package:flutter_test/flutter_test.dart';
import 'package:jellume/l10n/strings.dart';
import 'package:jellume/player/controls_area.dart';
import 'package:jellume/player/transport_controls.dart';
import 'package:jellume/ui/design/frost.dart';
import 'package:jellume/ui/design/icons.dart';
import 'package:jellume/ui/design/tokens.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {Size size = const Size(800, 400)}) => MaterialApp(
  localizationsDelegates: const [AppStrings.delegate],
  home: MediaQuery(
    data: MediaQueryData(size: size),
    child: Scaffold(backgroundColor: Colors.black, body: child),
  ),
);

void main() {
  test('a separate video surface downgrades only the high tier', () {
    expect(
      playbackRenderTier(FrostRenderTier.high, surfaceView: true),
      FrostRenderTier.standard,
    );
    expect(
      playbackRenderTier(FrostRenderTier.high, surfaceView: false),
      FrostRenderTier.high,
    );
    expect(
      playbackRenderTier(FrostRenderTier.lite, surfaceView: true),
      FrostRenderTier.lite,
    );
    expect(
      playbackRenderTier(FrostRenderTier.standard, surfaceView: true),
      FrostRenderTier.standard,
    );
  });

  testWidgets('PlaybackRenderScope publishes the downgraded tier', (
    tester,
  ) async {
    late FrostRenderTier seen;
    await tester.pumpWidget(
      FrostRenderScope(
        tier: FrostRenderTier.high,
        child: PlaybackRenderScope(
          surfaceView: true,
          child: Builder(
            builder: (context) {
              seen = FrostRenderScope.of(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(seen, FrostRenderTier.standard);
  });

  testWidgets('control keys fire, disable and expose their label', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        Row(
          children: [
            PlaybackControlButton(
              label: '选集',
              glyph: FrostGlyph.episodes,
              onPressed: () => taps++,
            ),
            const PlaybackControlButton(
              label: '字幕',
              glyph: FrostGlyph.subtitles,
              onPressed: null,
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('选集'));
    expect(taps, 1);
    final disabled = tester.widget<Opacity>(
      find
          .descendant(
            of: find.byWidgetPredicate(
              (w) => w is PlaybackControlButton && w.label == '字幕',
            ),
            matching: find.byType(Opacity),
          )
          .first,
    );
    expect(disabled.opacity, closeTo(.38, .001));
    expect(
      tester.getSize(
        find.byWidgetPredicate(
          (w) => w is PlaybackControlButton && w.label == '选集',
        ),
      ),
      const Size.square(48),
    );
  });

  testWidgets('rate chip shows the current rate and opens the speed menu', (
    tester,
  ) async {
    var opened = 0;
    await tester.pumpWidget(
      _app(
        Center(child: PlaybackRateChip(rate: 1.25, onPressed: () => opened++)),
      ),
    );
    expect(find.text('1.25×'), findsOneWidget);
    expect(PlaybackRateChip.label(1), '1.0×');
    await tester.tap(find.byType(PlaybackRateChip));
    expect(opened, 1);
  });

  testWidgets('timeline shows elapsed and remaining and seeks by drag', (
    tester,
  ) async {
    final changes = <double>[];
    await tester.pumpWidget(
      _app(
        Center(
          child: SizedBox(
            width: 600,
            child: PlaybackTimeline(
              position: 60000,
              duration: 600000,
              buffer: 120000,
              onChanged: changes.add,
            ),
          ),
        ),
      ),
    );
    expect(find.text('01:00'), findsOneWidget);
    expect(find.text('-09:00'), findsOneWidget);
    await tester.drag(find.byType(Slider), const Offset(120, 0));
    expect(changes, isNotEmpty);
  });

  testWidgets('mini timeline is read-only and takes no focus', (tester) async {
    final changes = <double>[];
    await tester.pumpWidget(
      _app(
        Center(
          child: SizedBox(
            width: 400,
            child: PlaybackTimeline(
              mini: true,
              position: 30000,
              duration: 60000,
              buffer: 0,
              onChanged: changes.add,
            ),
          ),
        ),
      ),
    );
    expect(tester.widget<Slider>(find.byType(Slider)).onChanged, isNull);
    await tester.drag(find.byType(Slider), const Offset(80, 0));
    expect(changes, isEmpty);
    expect(
      find.ancestor(
        of: find.byType(Slider),
        matching: find.byType(ExcludeFocus),
      ),
      findsWidgets,
    );
  });

  testWidgets('an open side panel collapses the capsule into the mini bar', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 400);
    addTearDown(tester.view.reset);
    Future<void> pump({required bool panel}) => tester.pumpWidget(
      _app(
        Align(
          alignment: Alignment.bottomCenter,
          child: PlaybackBottomControls(
            padding: const EdgeInsets.all(12),
            skip: null,
            visible: !panel,
            mini: const SizedBox(
              key: ValueKey('mini'),
              height: 20,
              child: ColoredBox(color: Colors.white),
            ),
            miniVisible: panel,
            miniEndInset: FrostSizes.sidePanelWidth + 16,
            child: const SizedBox(
              key: ValueKey('capsule'),
              width: double.infinity,
              height: 100,
              child: ColoredBox(color: Colors.white),
            ),
          ),
        ),
      ),
    );
    await pump(panel: false);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('capsule')).hitTestable(), findsOneWidget);
    expect(find.byKey(const ValueKey('mini')).hitTestable(), findsNothing);

    await pump(panel: true);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('capsule')).hitTestable(), findsNothing);
    final mini = tester.getRect(find.byKey(const ValueKey('mini')));
    expect(mini.left, 12);
    expect(mini.right, 800 - 12 - (FrostSizes.sidePanelWidth + 16));
  });
}
