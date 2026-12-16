import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jellume/player/transport_controls.dart';
import 'package:jellume/ui/design/icons.dart';
import 'package:jellume/ui/design/tokens.dart';
import 'package:jellume/ui/tv_mode.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final appleTv in [false, true]) {
    testWidgets('TV transport uses the shared icon row (appleTv=$appleTv)', (
      tester,
    ) async {
      final play = FocusNode();
      final timeline = FocusNode();
      addTearDown(play.dispose);
      addTearDown(timeline.dispose);
      final calls = <String>[];
      await tester.pumpWidget(
        TvMode(
          enabled: true,
          appleTv: appleTv,
          lightweightRendering: !appleTv,
          child: MaterialApp(
            theme: tvTheme(ThemeData.dark(), lightweightRendering: !appleTv),
            home: Scaffold(
              body: Builder(
                builder: (context) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    playbackSliderNavigation(
                      context,
                      play,
                      Slider(
                        focusNode: timeline,
                        value: .5,
                        onChanged: (_) => calls.add('seek'),
                      ),
                    ),
                    PlaybackTransportControls(
                      playing: true,
                      showSwitch: true,
                      rewindSeconds: 5,
                      forwardSeconds: 10,
                      playPauseFocusNode: play,
                      onPlayPause: () => calls.add('pause'),
                      onPrevious: () => calls.add('previous'),
                      onRewind: () => calls.add('rewind'),
                      onForward: () => calls.add('forward'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      final row = find.byType(PlaybackTransportControls);
      expect(
        find.descendant(of: row, matching: find.byType(PlaybackControlButton)),
        findsNWidgets(5),
      );
      expect(find.text('5'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      // The heavy primary key (70 dp on TV) sets the row height.
      expect(tester.getSize(row).height, 70);
      final labels = ['上一个', '快退 5 秒', '暂停', '快进 10 秒', '下一个'];
      final centers = labels
          .map((label) => tester.getCenter(_control(label)))
          .toList();
      for (var i = 1; i < centers.length; i++) {
        expect(centers[i].dx, greaterThan(centers[i - 1].dx));
        expect(centers[i].dy, centers.first.dy);
      }

      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
      }

      play.requestFocus();
      await tester.pumpAndSettle();
      expect(play.hasPrimaryFocus, isTrue);
      expect(
        find.byWidgetPredicate(
          (w) => w is FrostIcon && w.glyph == FrostGlyph.pause,
        ),
        findsOneWidget,
      );
      await press(LogicalKeyboardKey.select);
      await press(LogicalKeyboardKey.arrowLeft);
      await press(LogicalKeyboardKey.select);
      await press(LogicalKeyboardKey.arrowLeft);
      await press(LogicalKeyboardKey.select);
      expect(calls, ['pause', 'rewind', 'previous']);
      await press(LogicalKeyboardKey.arrowRight);
      await press(LogicalKeyboardKey.arrowRight);
      expect(play.hasFocus, isTrue);
      await press(LogicalKeyboardKey.arrowUp);
      expect(timeline.hasFocus, isTrue);
      final outline = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.byType(Slider),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(
        (outline.decoration as BoxDecoration).border,
        Border.all(
          color: FrostFocus.outlineColor,
          width: FrostFocus.outlineWidth,
        ),
      );
      await press(LogicalKeyboardKey.arrowRight);
      expect(calls.last, 'seek');
      await press(LogicalKeyboardKey.arrowDown);
      expect(play.hasFocus, isTrue);
      await press(LogicalKeyboardKey.arrowRight);
      await press(LogicalKeyboardKey.select);
      expect(calls.last, 'forward');
    });
  }
}

Finder _control(String label) => find.byWidgetPredicate(
  (w) => w is PlaybackControlButton && w.label == label,
);
