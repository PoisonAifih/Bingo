import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

abstract interface class SpeechEngine {
  Future<bool> canSpeak(String tag, {required bool offlineOnly});
  Future<void> speak(String text, String tag);
  Future<void> stop();
}

class TtsSpeechEngine implements SpeechEngine {
  TtsSpeechEngine({FlutterTts? tts}) : _tts = tts ?? FlutterTts() {
    _tts.setErrorHandler((dynamic message) {
      _failActiveSpeak(null, StateError('TTS error: $message'));
    });
  }

  final FlutterTts _tts;
  Future<void>? _initFuture;
  int _generation = 0;
  Completer<void>? _activeSpeak;

  Future<void> _ensureInitialized() {
    return _initFuture ??= _init();
  }

  Future<void> _init() async {
    await _tts.awaitSpeakCompletion(true);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      await _tts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playback,
        const <IosTextToSpeechAudioCategoryOptions>[],
      );
    }
  }

  @override
  Future<bool> canSpeak(String tag, {required bool offlineOnly}) async {
    await _ensureInitialized();
    final bool useInstalled =
        offlineOnly && !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final dynamic result = useInstalled
        ? await _tts.isLanguageInstalled(tag)
        : await _tts.isLanguageAvailable(tag);
    return result == true || result == 1;
  }

  @override
  Future<void> speak(String text, String tag) async {
    final int gen = ++_generation;
    _completeActiveSpeak();

    await _ensureInitialized();
    if (gen != _generation) {
      return;
    }

    final dynamic langResult = await _tts.setLanguage(tag);
    if (gen != _generation) {
      return;
    }
    if (langResult != 1) {
      throw StateError('TTS setLanguage($tag) failed: $langResult');
    }

    final Completer<void> completer = Completer<void>();
    _activeSpeak = completer;

    Future<dynamic> speakFuture;
    try {
      speakFuture = _tts.speak(text);
    } catch (error, stackTrace) {
      _failActiveSpeak(completer, error, stackTrace);
      return completer.future;
    }

    unawaited(
      speakFuture.then<void>(
        (dynamic result) {
          if (result == 1) {
            _completeActiveSpeak(completer);
          } else {
            _failActiveSpeak(
              completer,
              StateError('TTS speak failed: $result'),
            );
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          _failActiveSpeak(completer, error, stackTrace);
        },
      ),
    );

    return completer.future;
  }

  @override
  Future<void> stop() async {
    _generation++;
    _completeActiveSpeak();
    await _tts.stop();
  }

  void _completeActiveSpeak([Completer<void>? target]) {
    final Completer<void>? active = _activeSpeak;
    if (active == null) {
      return;
    }
    if (target != null && !identical(active, target)) {
      return;
    }
    _activeSpeak = null;
    if (!active.isCompleted) {
      active.complete();
    }
  }

  void _failActiveSpeak(
    Completer<void>? target,
    Object error, [
    StackTrace? stackTrace,
  ]) {
    final Completer<void>? active = _activeSpeak;
    if (active == null) {
      return;
    }
    if (target != null && !identical(active, target)) {
      return;
    }
    _activeSpeak = null;
    if (!active.isCompleted) {
      active.completeError(error, stackTrace);
    }
  }
}

abstract interface class ClipPlayer {
  Future<void> play(String assetPath);
  Future<void> stop();
}

class AssetClipPlayer implements ClipPlayer {
  AssetClipPlayer({AudioPlayer? player}) : _player = player ?? AudioPlayer();

  final AudioPlayer _player;
  int _generation = 0;
  Completer<void>? _activePlay;
  StreamSubscription<void>? _completeSub;

  @override
  Future<void> play(String assetPath) async {
    final int gen = ++_generation;
    await _finishActivePlay();
    if (gen != _generation) {
      return;
    }

    final Completer<void> completer = Completer<void>();
    _activePlay = completer;
    _completeSub = _player.onPlayerComplete.listen((_) {
      if (gen == _generation) {
        unawaited(_finishActivePlay());
      }
    });

    try {
      await _player.setSource(AssetSource(assetPath));
      if (gen != _generation) {
        return;
      }
      await _player.resume();
    } catch (_) {
      if (gen != _generation) {
        return;
      }
      await _finishActivePlay();
      rethrow;
    }

    if (gen != _generation) {
      return;
    }
    await completer.future;
  }

  @override
  Future<void> stop() async {
    _generation++;
    await _finishActivePlay();
    await _player.stop();
  }

  Future<void> dispose() async {
    _generation++;
    await _finishActivePlay();
    await _player.dispose();
  }

  Future<void> _finishActivePlay() async {
    final StreamSubscription<void>? sub = _completeSub;
    _completeSub = null;
    final Completer<void>? completer = _activePlay;
    _activePlay = null;
    await sub?.cancel();
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }
}
