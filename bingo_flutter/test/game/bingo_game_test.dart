import 'dart:async';
import 'dart:math';

import 'package:bingo_caller/game/bingo_game.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCaller implements Caller {
  final List<int> calledNumbers = <int>[];
  final List<Completer<void>> completers = <Completer<void>>[];
  int stopCount = 0;

  Future<void> Function(int number)? onCall;
  Future<void> Function()? onStop;

  @override
  Future<void> call(int number) {
    calledNumbers.add(number);
    if (onCall != null) {
      return onCall!(number);
    }
    final Completer<void> completer = Completer<void>();
    completers.add(completer);
    return completer.future;
  }

  @override
  Future<void> stop() {
    stopCount++;
    if (onStop != null) {
      return onStop!();
    }
    return Future<void>.value();
  }

  void completeLast() {
    if (completers.isNotEmpty && !completers.last.isCompleted) {
      completers.last.complete();
    }
  }
}

void main() {
  group('letterFor', () {
    test('maps boundaries 1..75 to B, I, N, G, O', () {
      expect(letterFor(1), 'B');
      expect(letterFor(15), 'B');
      expect(letterFor(16), 'I');
      expect(letterFor(30), 'I');
      expect(letterFor(31), 'N');
      expect(letterFor(45), 'N');
      expect(letterFor(46), 'G');
      expect(letterFor(60), 'G');
      expect(letterFor(61), 'O');
      expect(letterFor(75), 'O');
    });

    test('throws RangeError outside 1..75', () {
      expect(() => letterFor(0), throwsRangeError);
      expect(() => letterFor(-5), throwsRangeError);
      expect(() => letterFor(76), throwsRangeError);
    });
  });

  group('BingoGame', () {
    test('validates seconds range and refuses start at 0 seconds', () {
      final _FakeCaller caller = _FakeCaller();
      expect(() => BingoGame(caller: caller, seconds: -1), throwsRangeError);
      expect(() => BingoGame(caller: caller, seconds: 61), throwsRangeError);

      final BingoGame game = BingoGame(caller: caller, random: Random(1));
      expect(game.seconds, 0);
      expect(game.status, GameStatus.ready);
      expect(game.start(), isFalse);
      expect(game.status, GameStatus.ready);
      expect(game.called, isEmpty);
      expect(game.current, isNull);

      expect(() => game.setSeconds(-1), throwsRangeError);
      expect(() => game.setSeconds(61), throwsRangeError);
      game.setSeconds(60);
      expect(game.seconds, 60);
    });

    test('double start draws only one number and keeps one loop', () {
      fakeAsync((FakeAsync async) {
        final _FakeCaller caller = _FakeCaller();
        final BingoGame game = BingoGame(
          caller: caller,
          random: Random(2),
          seconds: 3,
        );

        expect(game.start(), isTrue);
        expect(game.called.length, 1);
        expect(game.start(), isFalse);
        expect(game.called.length, 1);
        expect(caller.calledNumbers.length, 1);

        caller.completeLast();
        async.elapse(const Duration(seconds: 3));
        expect(game.called.length, 2);
        expect(caller.calledNumbers.length, 2);

        game.dispose();
      });
    });

    test('full game calls all 75 exactly once and finishes with no pending timers', () {
      fakeAsync((FakeAsync async) {
        final _FakeCaller caller = _FakeCaller();
        final BingoGame game = BingoGame(
          caller: caller,
          random: Random(42),
          seconds: 5,
        );

        expect(game.start(), isTrue);
        expect(game.status, GameStatus.running);
        expect(game.called.length, 1);

        for (int i = 1; i < 75; i++) {
          caller.completeLast();
          async.elapse(const Duration(seconds: 5));
          expect(game.called.length, i + 1);
          expect(game.status, GameStatus.running);
        }

        // 75th number finishes when its call completes without waiting for the timer.
        caller.completeLast();
        async.flushMicrotasks();

        expect(game.status, GameStatus.finished);
        expect(game.called.length, 75);
        expect(
          game.called.toSet(),
          Set<int>.from(List<int>.generate(75, (int i) => i + 1)),
        );
        for (int n = 1; n <= 75; n++) {
          expect(game.isCalled(n), isTrue);
        }
        expect(caller.calledNumbers, game.called);
        expect(async.pendingTimers, isEmpty);
        expect(game.start(), isFalse);
        expect(() => game.called.add(99), throwsUnsupportedError);
      });
    });

    test('long call delays the next draw', () {
      fakeAsync((FakeAsync async) {
        final _FakeCaller caller = _FakeCaller();
        final BingoGame game = BingoGame(
          caller: caller,
          random: Random(3),
          seconds: 2,
        );

        game.start();
        async.elapse(const Duration(seconds: 5));
        expect(game.called.length, 1);

        caller.completeLast();
        async.flushMicrotasks();
        expect(game.called.length, 2);

        game.dispose();
      });
    });

    test('short call waits for the timer', () {
      fakeAsync((FakeAsync async) {
        final _FakeCaller caller = _FakeCaller();
        final BingoGame game = BingoGame(
          caller: caller,
          random: Random(4),
          seconds: 5,
        );

        game.start();
        async.elapse(const Duration(seconds: 1));
        caller.completeLast();
        async.flushMicrotasks();
        expect(game.called.length, 1);

        async.elapse(const Duration(seconds: 3));
        expect(game.called.length, 1);

        async.elapse(const Duration(seconds: 1));
        expect(game.called.length, 2);

        game.dispose();
      });
    });

    test('changing seconds while running applies from the next draw', () {
      fakeAsync((FakeAsync async) {
        final _FakeCaller caller = _FakeCaller();
        final BingoGame game = BingoGame(
          caller: caller,
          random: Random(5),
          seconds: 2,
        );

        game.start();
        game.setSeconds(6);
        caller.completeLast();

        // First draw still uses the original 2 seconds.
        async.elapse(const Duration(seconds: 2));
        expect(game.called.length, 2);

        // Second draw uses the updated 6 seconds.
        caller.completeLast();
        async.elapse(const Duration(seconds: 5));
        expect(game.called.length, 2);
        async.elapse(const Duration(seconds: 1));
        expect(game.called.length, 3);

        game.dispose();
      });
    });

    test('stop then late completion draws nothing', () {
      fakeAsync((FakeAsync async) {
        final _FakeCaller caller = _FakeCaller();
        final BingoGame game = BingoGame(
          caller: caller,
          random: Random(6),
          seconds: 2,
        );

        // Stop while ready does nothing.
        game.stop();
        expect(caller.stopCount, 0);
        expect(game.status, GameStatus.ready);

        game.start();
        final Completer<void> pending = caller.completers.last;
        game.stop();

        expect(game.status, GameStatus.stopped);
        expect(caller.stopCount, 1);
        expect(async.pendingTimers, isEmpty);

        pending.complete();
        async.elapse(const Duration(seconds: 30));

        expect(game.called.length, 1);
        expect(game.status, GameStatus.stopped);
        expect(async.pendingTimers, isEmpty);
      });
    });

    test('stop then start continues without repeats', () {
      fakeAsync((FakeAsync async) {
        final _FakeCaller caller = _FakeCaller();
        final BingoGame game = BingoGame(
          caller: caller,
          random: Random(7),
          seconds: 2,
        );

        game.start();
        final Completer<void> oldCall = caller.completers.last;
        final int first = game.current!;
        game.stop();

        expect(game.start(), isTrue);
        expect(game.status, GameStatus.running);
        expect(game.called.length, 2);
        expect(game.current, isNot(first));
        expect(game.called.toSet().length, 2);

        // Late completion from before stop must not advance the new run.
        async.elapse(const Duration(seconds: 2));
        oldCall.complete();
        async.flushMicrotasks();
        expect(game.called.length, 2);

        game.dispose();
      });
    });

    test('reset clears state, keeps seconds, and ignores late completions', () {
      fakeAsync((FakeAsync async) {
        final _FakeCaller caller = _FakeCaller();
        final BingoGame game = BingoGame(
          caller: caller,
          random: Random(8),
          seconds: 4,
        );

        game.start();
        final Completer<void> oldCall = caller.completers.last;
        game.reset();

        expect(game.status, GameStatus.ready);
        expect(game.current, isNull);
        expect(game.called, isEmpty);
        expect(game.previous, isEmpty);
        expect(game.seconds, 4);
        expect(caller.stopCount, 1);
        expect(async.pendingTimers, isEmpty);

        oldCall.complete();
        async.elapse(const Duration(seconds: 30));
        expect(game.called, isEmpty);
        expect(game.status, GameStatus.ready);

        // Late completion from before a reset also does not affect a newly started game.
        game.start();
        final Completer<void> staleCall = caller.completers.last;
        game.reset();
        game.start();
        async.elapse(const Duration(seconds: 4));
        staleCall.complete();
        async.flushMicrotasks();
        expect(game.called.length, 1);

        game.dispose();
      });
    });

    test('throwing caller does not stop the game', () {
      fakeAsync((FakeAsync async) {
        final _FakeCaller caller = _FakeCaller();
        int count = 0;
        caller.onCall = (int _) {
          count++;
          if (count == 1) {
            throw StateError('sync failure');
          }
          if (count == 2) {
            return Future<void>.error(StateError('async failure'));
          }
          return Future<void>.value();
        };

        final BingoGame game = BingoGame(
          caller: caller,
          random: Random(9),
          seconds: 2,
        );

        expect(game.start(), isTrue);
        expect(game.called.length, 1);
        expect(game.status, GameStatus.running);

        async.elapse(const Duration(seconds: 2));
        expect(game.called.length, 2);
        expect(game.status, GameStatus.running);

        async.elapse(const Duration(seconds: 2));
        expect(game.called.length, 3);
        expect(game.status, GameStatus.running);

        game.dispose();
      });
    });

    test('never-completing caller times out after 15 seconds, silences, and continues', () {
      fakeAsync((FakeAsync async) {
        final _FakeCaller caller = _FakeCaller();
        final BingoGame game = BingoGame(
          caller: caller,
          random: Random(10),
          seconds: 3,
        );

        game.start();
        async.elapse(const Duration(seconds: 14));
        expect(game.called.length, 1);
        expect(caller.stopCount, 0);

        async.elapse(const Duration(seconds: 1));
        expect(caller.stopCount, 1);
        expect(game.called.length, 2);

        game.dispose();
      });
    });

    test('throwing stop does not throw or leak unhandled errors', () {
      fakeAsync((FakeAsync async) {
        final _FakeCaller caller = _FakeCaller();
        final BingoGame game = BingoGame(
          caller: caller,
          random: Random(11),
          seconds: 2,
        );

        caller.onStop = () => throw StateError('sync stop failure');
        game.start();
        expect(() => game.stop(), returnsNormally);
        expect(game.status, GameStatus.stopped);
        expect(async.pendingTimers, isEmpty);

        caller.onStop = () => Future<void>.error(StateError('async stop failure'));
        game.start();
        expect(() => game.reset(), returnsNormally);
        async.flushMicrotasks();
        expect(game.status, GameStatus.ready);
        expect(async.pendingTimers, isEmpty);
      });
    });

    test('previous holds at most 4 numbers, newest first', () {
      fakeAsync((FakeAsync async) {
        final _FakeCaller caller = _FakeCaller();
        final BingoGame game = BingoGame(
          caller: caller,
          random: Random(12),
          seconds: 1,
        );

        expect(game.previous, isEmpty);
        game.start();
        expect(game.previous, isEmpty);

        for (int i = 0; i < 5; i++) {
          caller.completeLast();
          async.elapse(const Duration(seconds: 1));
        }

        final List<int> c = game.called;
        expect(c.length, 6);
        expect(game.current, c[5]);
        expect(game.previous, <int>[c[4], c[3], c[2], c[1]]);

        game.dispose();
      });
    });

    test('dispose while running cancels timers and never notifies afterwards', () {
      fakeAsync((FakeAsync async) {
        final _FakeCaller caller = _FakeCaller();
        final BingoGame game = BingoGame(
          caller: caller,
          random: Random(13),
          seconds: 2,
        );

        int notifications = 0;
        game.addListener(() => notifications++);

        game.start();
        final Completer<void> pending = caller.completers.last;
        final int countBeforeDispose = notifications;

        game.dispose();
        expect(async.pendingTimers, isEmpty);

        pending.complete();
        async.elapse(const Duration(seconds: 30));

        expect(notifications, countBeforeDispose);
        expect(game.called.length, 1);
      });
    });
  });
}
