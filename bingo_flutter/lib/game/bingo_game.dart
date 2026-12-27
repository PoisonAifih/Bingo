import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

String letterFor(int number) {
  RangeError.checkValueInInterval(number, 1, 75, 'number');
  if (number <= 15) return 'B';
  if (number <= 30) return 'I';
  if (number <= 45) return 'N';
  if (number <= 60) return 'G';
  return 'O';
}

abstract interface class Caller {
  Future<void> call(int number);
  Future<void> stop();
}

enum GameStatus { ready, running, stopped, finished }

class BingoGame extends ChangeNotifier {
  static const Duration callTimeout = Duration(seconds: 15);
  static const int maxRecordedGames = 5;

  BingoGame({
    required this._caller,
    this._random,
    int seconds = 0,
  })  : _seconds = seconds {
    RangeError.checkValueInInterval(seconds, 0, 60, 'seconds');
    _deck.shuffle(_random);
  }

  final Caller _caller;
  final Random? _random;
  final List<int> _deck = List<int>.generate(75, (int i) => i + 1);
  final List<int> _called = <int>[];
  final Set<int> _calledSet = <int>{};
  final List<Set<int>> _history = <Set<int>>[];

  int _seconds;
  GameStatus _status = GameStatus.ready;
  bool _currentGameRecorded = false;
  int _runToken = 0;
  Timer? _drawTimer;
  Timer? _callGuardTimer;
  bool _disposed = false;

  int get seconds => _seconds;
  GameStatus get status => _status;
  int? get current => _called.isEmpty ? null : _called.last;
  List<int> get called => List<int>.unmodifiable(_called);
  int get recordedGames => _history.length;

  bool isCalled(int number) => _calledSet.contains(number);

  List<({int number, int count})> mostCalled({int limit = 5}) {
    if (limit <= 0 || _history.isEmpty) {
      return const <({int number, int count})>[];
    }
    final Map<int, int> counts = <int, int>{};
    for (final Set<int> game in _history) {
      for (final int number in game) {
        counts[number] = (counts[number] ?? 0) + 1;
      }
    }
    final List<({int number, int count})> entries = counts.entries
        .map((MapEntry<int, int> e) => (number: e.key, count: e.value))
        .toList()
      ..sort((({int number, int count}) a, ({int number, int count}) b) {
        final int byCount = b.count.compareTo(a.count);
        return byCount != 0 ? byCount : a.number.compareTo(b.number);
      });
    if (entries.length > limit) {
      return List<({int number, int count})>.unmodifiable(
        entries.sublist(0, limit),
      );
    }
    return List<({int number, int count})>.unmodifiable(entries);
  }

  List<int> get previous {
    if (_called.length <= 1) return const <int>[];
    final int end = _called.length - 1;
    final int start = end > 4 ? end - 4 : 0;
    return List<int>.unmodifiable(_called.sublist(start, end).reversed);
  }

  void setSeconds(int value) {
    RangeError.checkValueInInterval(value, 0, 60, 'seconds');
    if (_disposed || _seconds == value) {
      return;
    }
    _seconds = value;
    _notify();
  }

  bool start() {
    if (_disposed ||
        _seconds == 0 ||
        _status == GameStatus.running ||
        _status == GameStatus.finished) {
      return false;
    }
    if (_called.length >= _deck.length) {
      _finishGame();
      return false;
    }
    _status = GameStatus.running;
    final int token = ++_runToken;
    _drawNext(token);
    return true;
  }

  void stop() {
    if (_disposed || _status != GameStatus.running) {
      return;
    }
    _runToken++;
    _cancelTimers();
    _status = GameStatus.stopped;
    _silenceCaller();
    _notify();
  }

  void reset() {
    if (_disposed) {
      return;
    }
    _runToken++;
    _cancelTimers();
    _recordCurrentGame();
    _called.clear();
    _calledSet.clear();
    _currentGameRecorded = false;
    _deck.shuffle(_random);
    _status = GameStatus.ready;
    _silenceCaller();
    _notify();
  }

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _runToken++;
    _cancelTimers();
    _silenceCaller();
    super.dispose();
  }

  void _drawNext(int token) {
    if (_disposed || token != _runToken || _status != GameStatus.running) {
      return;
    }
    if (_called.length >= _deck.length) {
      _finishGame();
      return;
    }

    final int number = _deck[_called.length];
    _called.add(number);
    _calledSet.add(number);
    final bool isLast = _called.length == _deck.length;
    _notify();

    if (_disposed || token != _runToken || _status != GameStatus.running) {
      return;
    }

    bool callDone = false;
    bool timerDone = isLast;

    void maybeAdvance() {
      if (_disposed || token != _runToken || _status != GameStatus.running) {
        return;
      }
      if (!callDone || !timerDone) {
        return;
      }
      if (isLast) {
        _finishGame();
      } else {
        _drawNext(token);
      }
    }

    void onCallFinished() {
      if (_disposed || token != _runToken || callDone) {
        return;
      }
      callDone = true;
      _callGuardTimer?.cancel();
      _callGuardTimer = null;
      maybeAdvance();
    }

    _callGuardTimer?.cancel();
    _callGuardTimer = Timer(callTimeout, () {
      if (_disposed || token != _runToken || callDone) {
        return;
      }
      _callGuardTimer = null;
      _silenceCaller();
      onCallFinished();
    });

    if (!isLast) {
      _drawTimer?.cancel();
      _drawTimer = Timer(Duration(seconds: _seconds), () {
        if (_disposed || token != _runToken) {
          return;
        }
        _drawTimer = null;
        timerDone = true;
        maybeAdvance();
      });
    }

    _invokeCall(number, onCallFinished);
  }

  void _invokeCall(int number, void Function() onDone) {
    Future<void> future;
    try {
      future = _caller.call(number);
    } catch (_) {
      onDone();
      return;
    }
    unawaited(
      future.then<void>(
        (_) => onDone(),
        onError: (Object _, StackTrace _) => onDone(),
      ),
    );
  }

  void _silenceCaller() {
    try {
      final Future<void> future = _caller.stop();
      unawaited(
        future.then<void>(
          (_) {},
          onError: (Object _, StackTrace _) {},
        ),
      );
    } catch (_) {}
  }

  void _cancelTimers() {
    _drawTimer?.cancel();
    _drawTimer = null;
    _callGuardTimer?.cancel();
    _callGuardTimer = null;
  }

  void _finishGame() {
    _status = GameStatus.finished;
    _recordCurrentGame();
    _notify();
  }

  void _recordCurrentGame() {
    if (_currentGameRecorded || _calledSet.isEmpty) {
      return;
    }
    _currentGameRecorded = true;
    _history.add(Set<int>.of(_calledSet));
    if (_history.length > maxRecordedGames) {
      _history.removeAt(0);
    }
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }
}
