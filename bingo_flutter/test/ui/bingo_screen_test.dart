import 'dart:math';

import 'package:bingo_caller/caller/app_language.dart';
import 'package:bingo_caller/caller/language_caller.dart';
import 'package:bingo_caller/caller/speech.dart';
import 'package:bingo_caller/game/bingo_game.dart';
import 'package:bingo_caller/main.dart';
import 'package:bingo_caller/settings/settings.dart';
import 'package:bingo_caller/ui/bingo_board.dart';
import 'package:bingo_caller/ui/bingo_dialogs.dart';
import 'package:bingo_caller/ui/bingo_screen.dart';
import 'package:bingo_caller/update/app_updater.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSpeechEngine implements SpeechEngine {
  _FakeSpeechEngine({this.available = true});

  bool available;

  @override
  Future<bool> canSpeak(String tag, {required bool offlineOnly}) async =>
      available;

  @override
  Future<void> speak(String text, String tag) async {}

  @override
  Future<void> stop() async {}
}

class _FakeClipPlayer implements ClipPlayer {
  @override
  Future<void> play(String assetPath) async {}

  @override
  Future<void> stop() async {}
}

Future<({BingoGame game, LanguageCaller caller, Settings settings})>
    _createHarness({
  int seconds = 0,
  AppLanguage language = indonesian,
  bool speechAvailable = true,
  int seed = 42,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'timer_seconds': seconds,
    'language_code': language.code,
  });
  final Settings settings = await Settings.load();
  final LanguageCaller caller = LanguageCaller(
    speech: _FakeSpeechEngine(available: speechAvailable),
    player: _FakeClipPlayer(),
    language: language,
  );
  final BingoGame game = BingoGame(
    caller: caller,
    random: Random(seed),
    seconds: seconds,
  );
  return (game: game, caller: caller, settings: settings);
}

class _FakeUpdater extends ChangeNotifier implements AppUpdater {
  @override
  UpdateOffer? offer;
  int checks = 0;
  int accepts = 0;
  int dismissals = 0;

  void offerStage(UpdateStage stage) {
    offer = UpdateOffer('0.3.0', 48, stage);
    notifyListeners();
  }

  @override
  Future<void> check() async => checks++;

  @override
  Future<void> accept() async {
    accepts++;
    offer = null;
  }

  @override
  void dismiss() {
    dismissals++;
    offer = null;
  }
}

Widget _wrapScreen({
  required BingoGame game,
  required LanguageCaller caller,
  required Settings settings,
  double textScale = 1.0,
  AppUpdater? updater,
}) {
  return MaterialApp(
    builder: (BuildContext context, Widget? child) {
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      );
    },
    home: BingoScreen(
      game: game,
      caller: caller,
      settings: settings,
      updater: updater,
    ),
  );
}

void main() {
  group('BingoScreen layout', () {
    const List<Size> sizes = <Size>[
      Size(320, 568),
      Size(360, 640),
      Size(390, 844),
      Size(412, 915),
      Size(800, 1280),
    ];

    testWidgets(
      'no overflow or exception across sizes, text scales, and languages',
      (WidgetTester tester) async {
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        for (final AppLanguage lang in appLanguages) {
          final ({BingoGame game, LanguageCaller caller, Settings settings}) h =
              await _createHarness(seconds: 1, language: lang);

          // Record one game so the most-called row is filled.
          h.game.start();
          await tester.pump(const Duration(seconds: 5));
          h.game.reset();

          // Draw 6 numbers so big ball, 4 small balls, and board marks show.
          h.game.start();
          await tester.pump(const Duration(seconds: 5));
          h.game.stop();

          for (final Size size in sizes) {
            tester.view.devicePixelRatio = 1.0;
            tester.view.physicalSize = size;

            for (final double scale in <double>[1.0, 2.0]) {
              await tester.pumpWidget(
                _wrapScreen(
                  game: h.game,
                  caller: h.caller,
                  settings: h.settings,
                  textScale: scale,
                ),
              );
              await tester.pump();
              expect(
                tester.takeException(),
                isNull,
                reason:
                    'Overflow/exception at ${size.width}x${size.height} '
                    'scale=$scale lang=${lang.code}',
              );
            }
          }

          h.game.dispose();
          h.caller.dispose();
        }
      },
    );

    testWidgets('font sizes grow with screen size', (WidgetTester tester) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ({BingoGame game, LanguageCaller caller, Settings settings}) h =
          await _createHarness(seconds: 1);
      addTearDown(() {
        h.game.dispose();
        h.caller.dispose();
      });

      h.game.start();
      h.game.stop();

      Future<({double buttonFont, double ballNumberFont, double infoFont})>
          measureAt(Size size) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = size;
        await tester.pumpWidget(
          _wrapScreen(game: h.game, caller: h.caller, settings: h.settings),
        );
        await tester.pump();

        final Text startText = tester.widget<Text>(
          find.descendant(
            of: find.byKey(const ValueKey<String>('btn-start')),
            matching: find.byType(Text),
          ),
        );
        final Iterable<Text> ballTexts = tester.widgetList<Text>(
          find.descendant(
            of: find.byKey(const ValueKey<String>('big-ball')),
            matching: find.byType(Text),
          ),
        );
        final Text infoText = tester.widget<Text>(
          find.descendant(
            of: find.byKey(const ValueKey<String>('btn-history')),
            matching: find.byType(Text),
          ),
        );
        return (
          buttonFont: startText.style!.fontSize!,
          ballNumberFont: ballTexts.last.style!.fontSize!,
          infoFont: infoText.style!.fontSize!,
        );
      }

      final ({double buttonFont, double ballNumberFont, double infoFont})
          small = await measureAt(const Size(320, 568));
      final ({double buttonFont, double ballNumberFont, double infoFont})
          large = await measureAt(const Size(800, 1280));

      expect(large.buttonFont, greaterThan(small.buttonFont));
      expect(large.ballNumberFont, greaterThan(small.ballNumberFont));
      expect(large.infoFont, greaterThan(small.infoFont));
    });

    testWidgets(
      'all five most-called entries are present at 320x568 with text scale 2.0 without ellipsis',
      (WidgetTester tester) async {
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final ({BingoGame game, LanguageCaller caller, Settings settings}) h =
            await _createHarness(seconds: 1);
        addTearDown(() {
          h.game.dispose();
          h.caller.dispose();
        });

        h.game.start();
        await tester.pump(const Duration(seconds: 5));
        h.game.reset();

        final List<({int number, int count})> top = h.game.mostCalled();
        expect(top.length, 5);

        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(320, 568);

        await tester.pumpWidget(
          _wrapScreen(
            game: h.game,
            caller: h.caller,
            settings: h.settings,
            textScale: 2.0,
          ),
        );
        await tester.pump();
        expect(
          find.byKey(const ValueKey<String>('most-called-text')),
          findsNothing,
        );
        await tester.tap(find.byKey(const ValueKey<String>('btn-history')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final Text mostCalledText = tester.widget<Text>(
          find.byKey(const ValueKey<String>('most-called-text')),
        );
        expect(mostCalledText.overflow, isNot(TextOverflow.ellipsis));
        for (final ({int number, int count}) entry in top) {
          expect(
            mostCalledText.data,
            contains('${letterFor(entry.number)}${entry.number} ×${entry.count}'),
          );
        }
      },
    );
  });

  group('BingoBoard marks', () {
    testWidgets(
      'marks are centred on the right cells for 1, 15, 38, 61, 75 at two sizes',
      (WidgetTester tester) async {
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        const List<int> numbers = <int>[1, 15, 38, 61, 75];
        for (final Size size in const <Size>[Size(360, 640), Size(800, 1280)]) {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = size;

          await tester.pumpWidget(
            const MaterialApp(
              home: Scaffold(
                body: BingoBoard(calledNumbers: numbers),
              ),
            ),
          );
          await tester.pump();

          final Rect boardRect = tester.getRect(
            find.byKey(const ValueKey<String>('bingo-board-image')),
          );

          for (final int n in numbers) {
            final int col = (n - 1) ~/ 15;
            final int row = (n - 1) % 15;
            final double expectedX = boardRect.left +
                (0.0071 + (col + 0.5) * (0.9929 - 0.0071) / 5) *
                    boardRect.width;
            final double expectedY = boardRect.top +
                (0.0687 + (row + 0.5) * (0.9937 - 0.0687) / 15) *
                    boardRect.height;

            final Offset actual = tester.getCenter(
              find.byKey(ValueKey<String>('board-mark-$n')),
            );
            expect(actual.dx, closeTo(expectedX, 0.5));
            expect(actual.dy, closeTo(expectedY, 0.5));
          }
        }
      },
    );
  });

  group('BingoScreen behaviour', () {
    testWidgets('history without games says so, and OK closes it',
        (WidgetTester tester) async {
      final ({BingoGame game, LanguageCaller caller, Settings settings}) h =
          await _createHarness();
      addTearDown(() {
        h.game.dispose();
        h.caller.dispose();
      });
      await tester.pumpWidget(
        _wrapScreen(game: h.game, caller: h.caller, settings: h.settings),
      );

      await tester.tap(find.byKey(const ValueKey<String>('btn-history')));
      await tester.pumpAndSettle();
      expect(find.text(indonesian.text.mostCalledEmpty), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('history-ok')));
      await tester.pumpAndSettle();
      expect(find.text(indonesian.text.mostCalledEmpty), findsNothing);
    });

    testWidgets('an update waits for the game and other dialogs',
        (WidgetTester tester) async {
      final ({BingoGame game, LanguageCaller caller, Settings settings}) h =
          await _createHarness(seconds: 1);
      final _FakeUpdater updater = _FakeUpdater();
      addTearDown(() {
        h.game.dispose();
        h.caller.dispose();
        updater.dispose();
      });
      final Finder dialog = find.byKey(const ValueKey<String>('update-dialog'));
      await tester.pumpWidget(
        _wrapScreen(
          game: h.game,
          caller: h.caller,
          settings: h.settings,
          updater: updater,
        ),
      );
      expect(updater.checks, 1);

      h.game.start();
      updater.offerStage(UpdateStage.ready);
      await tester.pump(const Duration(milliseconds: 500));
      expect(dialog, findsNothing);
      h.game.stop();
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);

      h.game.reset();
      await tester.pumpAndSettle();
      expect(dialog, findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('update-later')));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(updater.dismissals, 1);

      await tester.tap(find.byKey(const ValueKey<String>('btn-history')));
      await tester.pumpAndSettle();
      updater.offerStage(UpdateStage.askDownload);
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      await tester.tap(find.byKey(const ValueKey<String>('history-ok')));
      await tester.pumpAndSettle();
      expect(dialog, findsOneWidget);
      expect(find.textContaining('48 MB'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('update-accept')));
      await tester.pumpAndSettle();
      expect(updater.accepts, 1);
      expect(dialog, findsNothing);
    });

    testWidgets('start with 0 seconds shows set-timer message',
        (WidgetTester tester) async {
      final ({BingoGame game, LanguageCaller caller, Settings settings}) h =
          await _createHarness(seconds: 0);
      addTearDown(() {
        h.game.dispose();
        h.caller.dispose();
      });

      await tester.pumpWidget(
        _wrapScreen(game: h.game, caller: h.caller, settings: h.settings),
      );

      await tester.tap(find.byKey(const ValueKey<String>('btn-start')));
      await tester.pumpAndSettle();

      expect(find.text(indonesian.text.setTimerFirst), findsOneWidget);
      expect(h.game.status, GameStatus.ready);

      final Rect dialogRect = tester.getRect(
        find.byKey(const ValueKey<String>('set-timer-dialog')),
      );
      final Rect messageRect = tester.getRect(
        find.byKey(const ValueKey<String>('set-timer-message')),
      );
      expect(messageRect.center.dx, closeTo(dialogRect.center.dx, 1.0));

      await tester.tap(find.byKey(const ValueKey<String>('set-timer-ok')));
      await tester.pumpAndSettle();
      expect(find.text(indonesian.text.setTimerFirst), findsNothing);
    });

    testWidgets('timer OK saves and X discards', (WidgetTester tester) async {
      final ({BingoGame game, LanguageCaller caller, Settings settings}) h =
          await _createHarness(seconds: 0);
      addTearDown(() {
        h.game.dispose();
        h.caller.dispose();
      });

      await tester.pumpWidget(
        _wrapScreen(game: h.game, caller: h.caller, settings: h.settings),
      );

      // Open timer, move slider, tap X -> discarded.
      await tester.tap(find.byKey(const ValueKey<String>('btn-timer')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('timer-slider')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('timer-close')));
      await tester.pumpAndSettle();

      expect(h.game.seconds, 0);
      expect(h.settings.seconds, 0);

      // Open timer, move slider, tap OK -> applied and saved.
      await tester.tap(find.byKey(const ValueKey<String>('btn-timer')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('timer-slider')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('timer-ok')));
      await tester.pumpAndSettle();

      expect(h.game.seconds, greaterThan(0));
      expect(h.settings.seconds, h.game.seconds);
    });

    testWidgets('language switch changes texts and is saved',
        (WidgetTester tester) async {
      final ({BingoGame game, LanguageCaller caller, Settings settings}) h =
          await _createHarness(seconds: 5, language: indonesian);
      addTearDown(() {
        h.game.dispose();
        h.caller.dispose();
      });

      await tester.pumpWidget(
        _wrapScreen(game: h.game, caller: h.caller, settings: h.settings),
      );

      expect(find.text(indonesian.text.start), findsOneWidget);
      expect(find.text('Bahasa Indonesia'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('btn-language')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(english.name));
      await tester.pumpAndSettle();

      expect(find.text(english.text.start), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(h.caller.language, english);
      expect(h.settings.languageCode, english.code);
    });

    testWidgets('start and stop enabled states match game status',
        (WidgetTester tester) async {
      final ({BingoGame game, LanguageCaller caller, Settings settings}) h =
          await _createHarness(seconds: 1);
      addTearDown(() {
        h.game.dispose();
        h.caller.dispose();
      });

      await tester.pumpWidget(
        _wrapScreen(game: h.game, caller: h.caller, settings: h.settings),
      );

      BoxButton startButton() => tester.widget<BoxButton>(
            find.byKey(const ValueKey<String>('btn-start')),
          );
      BoxButton stopButton() => tester.widget<BoxButton>(
            find.byKey(const ValueKey<String>('btn-stop')),
          );

      expect(startButton().onPressed, isNotNull);
      expect(stopButton().onPressed, isNull);

      await tester.tap(find.byKey(const ValueKey<String>('btn-start')));
      await tester.pump();
      expect(startButton().onPressed, isNull);
      expect(stopButton().onPressed, isNotNull);

      await tester.tap(find.byKey(const ValueKey<String>('btn-stop')));
      await tester.pump();
      expect(startButton().onPressed, isNotNull);
      expect(stopButton().onPressed, isNull);

      // Finish the game (74 remaining draws at 1s each).
      await tester.tap(find.byKey(const ValueKey<String>('btn-start')));
      for (int i = 0; i < 74; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pump();
      expect(h.game.status, GameStatus.finished);
      expect(startButton().onPressed, isNull);
      expect(stopButton().onPressed, isNull);
    });

    testWidgets('backgrounding the app stops a running game',
        (WidgetTester tester) async {
      final ({BingoGame game, LanguageCaller caller, Settings settings}) h =
          await _createHarness(seconds: 5);
      addTearDown(() {
        h.game.dispose();
        h.caller.dispose();
      });

      await tester.pumpWidget(
        _wrapScreen(game: h.game, caller: h.caller, settings: h.settings),
      );

      h.game.start();
      await tester.pump();
      expect(h.game.status, GameStatus.running);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(h.game.status, GameStatus.stopped);

      h.game.start();
      await tester.pump();
      expect(h.game.status, GameStatus.running);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      expect(h.game.status, GameStatus.stopped);
    });

    testWidgets('voiceMissing and gameOver are shown without moving the board',
        (WidgetTester tester) async {
      final ({BingoGame game, LanguageCaller caller, Settings settings}) h =
          await _createHarness(
        seconds: 1,
        language: english,
        speechAvailable: false,
      );
      addTearDown(() {
        h.game.dispose();
        h.caller.dispose();
      });

      await tester.pumpWidget(
        _wrapScreen(game: h.game, caller: h.caller, settings: h.settings),
      );

      final Rect boardBefore = tester.getRect(
        find.byKey(const ValueKey<String>('bingo-board-image')),
      );

      h.game.start();
      await tester.pump();
      await tester.pump();

      expect(find.text(english.text.voiceMissing), findsOneWidget);
      expect(
        tester.getRect(find.byKey(const ValueKey<String>('bingo-board-image'))),
        boardBefore,
      );

      for (int i = 0; i < 74; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pump();

      expect(h.game.status, GameStatus.finished);
      expect(find.text(english.text.gameOver), findsOneWidget);
      expect(
        tester.getRect(find.byKey(const ValueKey<String>('bingo-board-image'))),
        boardBefore,
      );
    });

    testWidgets(
      'BingoApp onAwakeChanged toggles once on start and stop without repeating per draw',
      (WidgetTester tester) async {
        final ({BingoGame game, LanguageCaller caller, Settings settings}) h =
            await _createHarness(seconds: 1);
        final List<bool> awakeEvents = <bool>[];
        bool disposed = false;

        await tester.pumpWidget(
          BingoApp(
            game: h.game,
            caller: h.caller,
            settings: h.settings,
            onAwakeChanged: awakeEvents.add,
            onDispose: () {
              disposed = true;
              h.game.dispose();
              h.caller.dispose();
            },
          ),
        );
        await tester.pump();
        expect(awakeEvents, isEmpty);

        h.game.start();
        await tester.pump(const Duration(seconds: 3));
        expect(h.game.called.length, greaterThan(1));
        expect(awakeEvents, <bool>[true]);

        h.game.stop();
        await tester.pump();
        expect(awakeEvents, <bool>[true, false]);

        // Start again and dispose while running: onAwakeChanged(false) fires before dispose.
        h.game.start();
        await tester.pump();
        expect(awakeEvents, <bool>[true, false, true]);

        await tester.pumpWidget(const SizedBox.shrink());
        expect(disposed, isTrue);
        expect(awakeEvents, <bool>[true, false, true, false]);
      },
    );
  });
}
