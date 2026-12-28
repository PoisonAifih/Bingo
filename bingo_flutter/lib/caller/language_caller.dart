import 'dart:async';

import 'package:bingo_caller/caller/app_language.dart';
import 'package:bingo_caller/caller/speech.dart';
import 'package:bingo_caller/game/bingo_game.dart';
import 'package:flutter/foundation.dart';

class LanguageCaller implements Caller {
  static const Duration canSpeakTimeout = Duration(seconds: 2);

  LanguageCaller({
    required this._speech,
    required this._player,
    required this._language,
  });

  final SpeechEngine _speech;
  final ClipPlayer _player;
  final ValueNotifier<bool> _voiceMissing = ValueNotifier<bool>(false);

  AppLanguage _language;
  int _callToken = 0;
  Future<void>? _pendingStop;
  Timer? _canSpeakTimer;
  Completer<bool>? _canSpeakCompleter;
  bool _disposed = false;

  AppLanguage get language => _language;

  set language(AppLanguage value) {
    if (_language == value) {
      return;
    }
    _language = value;
    _setVoiceMissing(false);
  }

  ValueListenable<bool> get voiceMissing => _voiceMissing;

  @override
  Future<void> call(int number) async {
    final int token = ++_callToken;
    final AppLanguage lang = _language;
    final String letter = letterFor(number);

    final Future<void>? pendingStop = _pendingStop;
    if (pendingStop != null) {
      await pendingStop;
    }
    if (!_isActive(token)) return;

    final String? voiceTag = lang.voiceTag;
    final String? folder = lang.recordingsFolder;
    final bool hasRecordings = folder != null;

    if (voiceTag != null) {
      final bool available = await _checkCanSpeak(
        voiceTag,
        offlineOnly: hasRecordings,
      );
      if (!_isActive(token)) return;

      if (available) {
        try {
          final String spoken = lang.spell?.call(number) ?? '$number';
          await _speech.speak('$letter, $spoken', voiceTag);
          if (!_isActive(token)) return;
          _setVoiceMissing(false);
          return;
        } catch (_) {
          if (!_isActive(token)) return;
        }
      }
    }

    if (hasRecordings) {
      try {
        await _player.play('$folder/$letter$number.mp3');
        if (!_isActive(token)) return;
        _setVoiceMissing(false);
      } catch (_) {
        if (!_isActive(token)) return;
        _setVoiceMissing(true);
      }
      return;
    }

    _setVoiceMissing(true);
  }

  @override
  Future<void> stop() {
    _callToken++;
    _cancelCanSpeak();
    final Future<void> stopFuture = Future.wait<void>(<Future<void>>[
      _safeStop(_speech.stop),
      _safeStop(_player.stop),
    ]).then<void>((_) {});
    _pendingStop = stopFuture;
    return stopFuture;
  }

  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _callToken++;
    _cancelCanSpeak();
    _voiceMissing.dispose();
  }

  Future<bool> _checkCanSpeak(String tag, {required bool offlineOnly}) {
    _cancelCanSpeak();
    final Completer<bool> completer = Completer<bool>();
    _canSpeakCompleter = completer;
    final Timer timer = Timer(canSpeakTimeout, () {
      if (identical(_canSpeakCompleter, completer)) {
        _cancelCanSpeak();
      }
    });
    _canSpeakTimer = timer;

    Future<bool> check;
    try {
      check = _speech.canSpeak(tag, offlineOnly: offlineOnly);
    } catch (_) {
      if (identical(_canSpeakCompleter, completer)) {
        _cancelCanSpeak();
      }
      return Future<bool>.value(false);
    }

    unawaited(
      check.then<void>(
        (bool available) {
          if (identical(_canSpeakTimer, timer)) {
            _canSpeakTimer = null;
          }
          timer.cancel();
          if (identical(_canSpeakCompleter, completer)) {
            _canSpeakCompleter = null;
          }
          if (!completer.isCompleted) {
            completer.complete(available);
          }
        },
        onError: (Object _, StackTrace _) {
          if (identical(_canSpeakTimer, timer)) {
            _canSpeakTimer = null;
          }
          timer.cancel();
          if (identical(_canSpeakCompleter, completer)) {
            _canSpeakCompleter = null;
          }
          if (!completer.isCompleted) {
            completer.complete(false);
          }
        },
      ),
    );

    return completer.future;
  }

  void _cancelCanSpeak() {
    _canSpeakTimer?.cancel();
    _canSpeakTimer = null;
    final Completer<bool>? completer = _canSpeakCompleter;
    _canSpeakCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete(false);
    }
  }

  Future<void> _safeStop(Future<void> Function() fn) async {
    try {
      await fn();
    } catch (_) {}
  }

  bool _isActive(int token) => !_disposed && token == _callToken;

  void _setVoiceMissing(bool value) {
    if (!_disposed && _voiceMissing.value != value) {
      _voiceMissing.value = value;
    }
  }
}
