import 'dart:math';

import 'package:bingo_caller/game/bingo_game.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

class _InstantCaller implements Caller {
  @override
  Future<void> call(int number) => Future<void>.value();

  @override
  Future<void> stop() => Future<void>.value();
}

void _drawCount(BingoGame game, FakeAsync async, int count) {
  expect(game.start(), isTrue);
  for (int i = 1; i < count; i++) {
    async.elapse(Duration(seconds: game.seconds));
  }
  async.flushMicrotasks();
}

void main() {
  group('BingoGame most-called history', () {
    test('empty at first and excludes game in progress', () {
      fakeAsync((FakeAsync async) {
        final BingoGame game = BingoGame(
          caller: _InstantCaller(),
          random: Random(1),
          seconds: 1,
        );

        expect(game.recordedGames, 0);
        expect(game.mostCalled(), isEmpty);

        _drawCount(game, async, 5);
        expect(game.status, GameStatus.running);
        expect(game.recordedGames, 0);
        expect(game.mostCalled(), isEmpty);

        game.dispose();
      });
    });

    test('reset with no numbers records nothing', () {
      final BingoGame game = BingoGame(
        caller: _InstantCaller(),
        random: Random(2),
        seconds: 1,
      );

      game.reset();
      expect(game.recordedGames, 0);
      expect(game.mostCalled(), isEmpty);
    });

    test('reset mid-game records the called numbers', () {
      fakeAsync((FakeAsync async) {
        final BingoGame game = BingoGame(
          caller: _InstantCaller(),
          random: Random(3),
          seconds: 1,
        );

        _drawCount(game, async, 3);
        final List<int> expected = List<int>.of(game.called)..sort();

        game.reset();
        expect(game.recordedGames, 1);
        expect(
          game.mostCalled(),
          expected.map((int n) => (number: n, count: 1)).toList(),
        );
      });
    });

    test('finished then reset records the game only once', () {
      fakeAsync((FakeAsync async) {
        final BingoGame game = BingoGame(
          caller: _InstantCaller(),
          random: Random(4),
          seconds: 1,
        );

        _drawCount(game, async, 75);
        expect(game.status, GameStatus.finished);
        expect(game.recordedGames, 1);
        expect(game.mostCalled(limit: 75).length, 75);
        expect(game.mostCalled().every((({int number, int count}) e) => e.count == 1), isTrue);

        game.reset();
        expect(game.recordedGames, 1);
        expect(game.mostCalled().every((({int number, int count}) e) => e.count == 1), isTrue);
      });
    });

    test('stop and start continues the same game', () {
      fakeAsync((FakeAsync async) {
        final BingoGame game = BingoGame(
          caller: _InstantCaller(),
          random: Random(5),
          seconds: 1,
        );

        game.start();
        final int first = game.current!;
        game.stop();
        expect(game.recordedGames, 0);

        game.start();
        final int second = game.current!;
        game.reset();

        final List<int> expected = <int>[first, second]..sort();
        expect(game.recordedGames, 1);
        expect(
          game.mostCalled(),
          expected.map((int n) => (number: n, count: 1)).toList(),
        );
      });
    });

    test('a sixth game drops the oldest game', () {
      fakeAsync((FakeAsync async) {
        final BingoGame game = BingoGame(
          caller: _InstantCaller(),
          random: Random(6),
          seconds: 1,
        );

        // Game 1 calls all 75 numbers.
        _drawCount(game, async, 75);
        game.reset();
        expect(game.recordedGames, 1);

        // Games 2..5 call 1 number each.
        final List<int> recent = <int>[];
        for (int i = 0; i < 4; i++) {
          game.start();
          recent.add(game.current!);
          game.reset();
        }
        expect(game.recordedGames, 5);
        expect(game.mostCalled(limit: 75).length, 75);

        // Game 6 calls 1 number and drops Game 1.
        game.start();
        recent.add(game.current!);
        game.reset();

        expect(game.recordedGames, 5);

        final Map<int, int> expectedCounts = <int, int>{};
        for (final int n in recent) {
          expectedCounts[n] = (expectedCounts[n] ?? 0) + 1;
        }
        final List<({int number, int count})> expected = expectedCounts.entries
            .map((MapEntry<int, int> e) => (number: e.key, count: e.value))
            .toList()
          ..sort((({int number, int count}) a, ({int number, int count}) b) {
            final int byCount = b.count.compareTo(a.count);
            return byCount != 0 ? byCount : a.number.compareTo(b.number);
          });

        expect(game.mostCalled(limit: 75), expected);
      });
    });

    test('orders by highest count, breaks ties by lower number, and respects limit', () {
      fakeAsync((FakeAsync async) {
        final BingoGame game = BingoGame(
          caller: _InstantCaller(),
          random: Random(7),
          seconds: 1,
        );

        // Game 1: 5 numbers.
        _drawCount(game, async, 5);
        final List<int> game1 = List<int>.of(game.called)..sort();
        game.reset();

        // Game 2: all 75 numbers.
        _drawCount(game, async, 75);
        expect(game.status, GameStatus.finished);
        expect(game.recordedGames, 2);

        final List<int> onlyInGame2 = List<int>.generate(75, (int i) => i + 1)
            .where((int n) => !game1.contains(n))
            .toList();

        // Default limit is 5: the 5 numbers with count 2, ascending.
        expect(
          game.mostCalled(),
          game1.map((int n) => (number: n, count: 2)).toList(),
        );

        // Smaller limit truncates.
        expect(
          game.mostCalled(limit: 3),
          game1.take(3).map((int n) => (number: n, count: 2)).toList(),
        );

        // Larger limit includes count 1 numbers ordered ascending after count 2.
        expect(
          game.mostCalled(limit: 8),
          <({int number, int count})>[
            ...game1.map((int n) => (number: n, count: 2)),
            ...onlyInGame2.take(3).map((int n) => (number: n, count: 1)),
          ],
        );

        expect(game.mostCalled(limit: 0), isEmpty);
      });
    });

    test('a new BingoGame starts with empty history', () {
      fakeAsync((FakeAsync async) {
        final BingoGame first = BingoGame(
          caller: _InstantCaller(),
          random: Random(8),
          seconds: 1,
        );

        _drawCount(first, async, 3);
        first.reset();
        expect(first.recordedGames, 1);

        final BingoGame second = BingoGame(
          caller: _InstantCaller(),
          random: Random(8),
          seconds: 1,
        );
        expect(second.recordedGames, 0);
        expect(second.mostCalled(), isEmpty);
      });
    });
  });
}
