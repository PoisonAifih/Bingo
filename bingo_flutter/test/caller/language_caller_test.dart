import 'dart:async';

import 'package:bingo_caller/caller/app_language.dart';
import 'package:bingo_caller/caller/language_caller.dart';
import 'package:bingo_caller/caller/speech.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSpeechEngine implements SpeechEngine {
  final List<({String tag, bool offlineOnly})> canSpeakCalls =
      <({String tag, bool offlineOnly})>[];
  final List<({String text, String tag})> speakCalls =
      <({String text, String tag})>[];
  int stopCount = 0;

  Future<bool> Function(String tag, bool offlineOnly)? onCanSpeak;
  Future<void> Function(String text, String tag)? onSpeak;
  Future<void> Function()? onStop;

  @override
  Future<bool> canSpeak(String tag, {required bool offlineOnly}) {
    canSpeakCalls.add((tag: tag, offlineOnly: offlineOnly));
    if (onCanSpeak != null) {
      return onCanSpeak!(tag, offlineOnly);
    }
    return Future<bool>.value(true);
  }

  @override
  Future<void> speak(String text, String tag) {
    speakCalls.add((text: text, tag: tag));
    if (onSpeak != null) {
      return onSpeak!(text, tag);
    }
    return Future<void>.value();
  }

  @override
  Future<void> stop() {
    stopCount++;
    if (onStop != null) {
      return onStop!();
    }
    return Future<void>.value();
  }
}

class _FakeClipPlayer implements ClipPlayer {
  final List<String> playedPaths = <String>[];
  int stopCount = 0;

  Future<void> Function(String assetPath)? onPlay;
  Future<void> Function()? onStop;

  @override
  Future<void> play(String assetPath) {
    playedPaths.add(assetPath);
    if (onPlay != null) {
      return onPlay!(assetPath);
    }
    return Future<void>.value();
  }

  @override
  Future<void> stop() {
    stopCount++;
    if (onStop != null) {
      return onStop!();
    }
    return Future<void>.value();
  }
}

/// Prefers the phone's voice and falls back to recordings.
final AppLanguage _voiceFirst = AppLanguage(
  code: 'test',
  name: 'Test',
  voiceTag: 'id-ID',
  recordingsFolder: 'audio/id',
  text: indonesian.text,
);

void main() {
  group('appLanguages', () {
    test('each language entry has complete non-empty fields', () {
      expect(appLanguages, containsAll(<AppLanguage>[indonesian, english]));
      for (final AppLanguage lang in appLanguages) {
        expect(lang.code, isNotEmpty);
        expect(lang.name, isNotEmpty);
        final AppText t = lang.text;
        for (final String value in <String>[
          t.start,
          t.stop,
          t.reset,
          t.timer,
          t.seconds,
          t.setTimerFirst,
          t.ok,
          t.gameOver,
          t.voiceMissing,
          t.history,
          t.updateReady,
          t.updateAvailable,
          t.updateFailed,
          t.install,
          t.download,
          t.retry,
          t.later,
          t.mostCalled,
          t.mostCalledEmpty,
          t.language,
        ]) {
          expect(value, isNotEmpty);
        }
      }
      expect(languageFor('id'), indonesian);
      expect(languageFor('en'), english);
      expect(languageFor('unknown'), indonesian);
      expect(languageFor(null), indonesian);
    });
  });

  group('LanguageCaller', () {
    test('Hokkian numbers are spelled out in full', () {
      expect(
        <int, String>{
          for (final int n in <int>[1, 7, 8, 10, 11, 18, 20, 21, 44, 70, 75])
            n: spellHokkian(n),
        },
        <int, String>{
          1: 'it',
          7: 'cit',
          8: 'pek',
          10: 'chap',
          11: 'chap it',
          18: 'chap pek',
          20: 'ji chap',
          21: 'ji chap it',
          44: 'si chap si',
          70: 'cit chap',
          75: 'cit chap go',
        },
      );
      expect(
        <String>{for (int n = 1; n <= 75; n++) spellHokkian(n)},
        hasLength(75),
      );
    });

    test('Hokkian is read by the Indonesian phone voice', () async {
      final _FakeSpeechEngine speech = _FakeSpeechEngine();
      final _FakeClipPlayer player = _FakeClipPlayer();
      final LanguageCaller caller = LanguageCaller(
        speech: speech,
        player: player,
        language: languageFor('nan'),
      );

      await caller.call(44);

      expect(speech.speakCalls, <({String text, String tag})>[
        (text: 'N, si chap si', tag: 'id-ID'),
      ]);
      expect(player.playedPaths, isEmpty);

      caller.dispose();
    });

    test('Indonesian always plays the recordings, never the phone voice',
        () async {
      final _FakeSpeechEngine speech = _FakeSpeechEngine();
      final _FakeClipPlayer player = _FakeClipPlayer();
      final LanguageCaller caller = LanguageCaller(
        speech: speech,
        player: player,
        language: indonesian,
      );

      await caller.call(44);

      expect(player.playedPaths, <String>['audio/id/N44.mp3']);
      expect(speech.canSpeakCalls, isEmpty);
      expect(speech.speakCalls, isEmpty);

      caller.dispose();
    });

    test('uses speech when available and cancels canSpeak timer', () {
      fakeAsync((FakeAsync async) {
        final _FakeSpeechEngine speech = _FakeSpeechEngine();
        final _FakeClipPlayer player = _FakeClipPlayer();
        final LanguageCaller caller = LanguageCaller(
          speech: speech,
          player: player,
          language: _voiceFirst,
        );

        unawaited(caller.call(7));
        async.flushMicrotasks();

        expect(speech.canSpeakCalls, <({String tag, bool offlineOnly})>[
          (tag: 'id-ID', offlineOnly: true),
        ]);
        expect(speech.speakCalls, <({String text, String tag})>[
          (text: 'B, 7', tag: 'id-ID'),
        ]);
        expect(player.playedPaths, isEmpty);
        expect(caller.voiceMissing.value, isFalse);
        expect(async.pendingTimers, isEmpty);

        caller.dispose();
      });
    });

    test('uses the right clip path for boundary numbers when falling back', () async {
      final _FakeSpeechEngine speech = _FakeSpeechEngine()
        ..onCanSpeak = (String _, bool _) async => false;
      final _FakeClipPlayer player = _FakeClipPlayer();
      final LanguageCaller caller = LanguageCaller(
        speech: speech,
        player: player,
        language: _voiceFirst,
      );

      await caller.call(1);
      await caller.call(15);
      await caller.call(16);
      await caller.call(75);

      expect(player.playedPaths, <String>[
        'audio/id/B1.mp3',
        'audio/id/B15.mp3',
        'audio/id/I16.mp3',
        'audio/id/O75.mp3',
      ]);
      expect(speech.speakCalls, isEmpty);
      expect(caller.voiceMissing.value, isFalse);

      caller.dispose();
    });

    test('falls back to recordings when canSpeak takes over 2 seconds', () {
      fakeAsync((FakeAsync async) {
        final Completer<bool> neverCompletes = Completer<bool>();
        final _FakeSpeechEngine speech = _FakeSpeechEngine()
          ..onCanSpeak = (String _, bool _) => neverCompletes.future;
        final _FakeClipPlayer player = _FakeClipPlayer();
        final LanguageCaller caller = LanguageCaller(
          speech: speech,
          player: player,
          language: _voiceFirst,
        );

        bool done = false;
        unawaited(caller.call(16).then((_) => done = true));
        async.elapse(const Duration(seconds: 1));
        expect(done, isFalse);
        expect(player.playedPaths, isEmpty);

        async.elapse(const Duration(seconds: 1));
        expect(done, isTrue);
        expect(player.playedPaths, <String>['audio/id/I16.mp3']);
        expect(speech.speakCalls, isEmpty);
        expect(async.pendingTimers, isEmpty);

        caller.dispose();
      });
    });

    test('falls back to recordings when speak throws', () async {
      final _FakeSpeechEngine speech = _FakeSpeechEngine()
        ..onSpeak = (String _, String _) async {
          throw StateError('tts failed');
        };
      final _FakeClipPlayer player = _FakeClipPlayer();
      final LanguageCaller caller = LanguageCaller(
        speech: speech,
        player: player,
        language: _voiceFirst,
      );

      await caller.call(31);

      expect(speech.speakCalls.length, 1);
      expect(player.playedPaths, <String>['audio/id/N31.mp3']);
      expect(caller.voiceMissing.value, isFalse);

      caller.dispose();
    });

    test('passes offlineOnly false when language has no recordings', () async {
      final _FakeSpeechEngine speech = _FakeSpeechEngine();
      final _FakeClipPlayer player = _FakeClipPlayer();
      final LanguageCaller caller = LanguageCaller(
        speech: speech,
        player: player,
        language: english,
      );

      await caller.call(46);

      expect(speech.canSpeakCalls, <({String tag, bool offlineOnly})>[
        (tag: 'en-US', offlineOnly: false),
      ]);
      expect(speech.speakCalls, <({String text, String tag})>[
        (text: 'G, 46', tag: 'en-US'),
      ]);

      caller.dispose();
    });

    test('English with no voice sets voiceMissing and completes, then clears', () async {
      bool available = false;
      final _FakeSpeechEngine speech = _FakeSpeechEngine()
        ..onCanSpeak = (String _, bool _) async => available;
      final _FakeClipPlayer player = _FakeClipPlayer();
      final LanguageCaller caller = LanguageCaller(
        speech: speech,
        player: player,
        language: english,
      );

      await caller.call(10);
      expect(caller.voiceMissing.value, isTrue);
      expect(player.playedPaths, isEmpty);

      // Clears after a call that is heard.
      available = true;
      await caller.call(11);
      expect(caller.voiceMissing.value, isFalse);

      // Set again, then clears when language changes.
      available = false;
      await caller.call(12);
      expect(caller.voiceMissing.value, isTrue);

      caller.language = _voiceFirst;
      expect(caller.voiceMissing.value, isFalse);

      caller.dispose();
    });

    test('stop during canSpeak plays nothing afterwards', () {
      fakeAsync((FakeAsync async) {
        final Completer<bool> canSpeakCompleter = Completer<bool>();
        final _FakeSpeechEngine speech = _FakeSpeechEngine()
          ..onCanSpeak = (String _, bool _) => canSpeakCompleter.future;
        final _FakeClipPlayer player = _FakeClipPlayer();
        final LanguageCaller caller = LanguageCaller(
          speech: speech,
          player: player,
          language: english,
        );

        unawaited(caller.call(5));
        async.flushMicrotasks();

        unawaited(caller.stop());
        async.flushMicrotasks();
        expect(async.pendingTimers, isEmpty);

        canSpeakCompleter.complete(true);
        async.elapse(const Duration(seconds: 5));

        expect(speech.speakCalls, isEmpty);
        expect(player.playedPaths, isEmpty);
        expect(caller.voiceMissing.value, isFalse);

        caller.dispose();
      });
    });

    test('stop during speak plays no fallback and does not change voiceMissing', () async {
      final Completer<void> speakCompleter = Completer<void>();
      final _FakeSpeechEngine speech = _FakeSpeechEngine()
        ..onSpeak = (String _, String _) => speakCompleter.future;
      final _FakeClipPlayer player = _FakeClipPlayer();
      final LanguageCaller caller = LanguageCaller(
        speech: speech,
        player: player,
        language: _voiceFirst,
      );

      final Future<void> callFuture = caller.call(20);
      await Future<void>.delayed(Duration.zero);

      await caller.stop();
      speakCompleter.completeError(StateError('interrupted'));
      await callFuture;

      expect(player.playedPaths, isEmpty);
      expect(caller.voiceMissing.value, isFalse);

      caller.dispose();
    });

    test('call right after a slow stop waits for stop to finish', () async {
      final Completer<void> stopCompleter = Completer<void>();
      final List<String> events = <String>[];
      final _FakeSpeechEngine speech = _FakeSpeechEngine()
        ..onStop = () async {
          events.add('stop.start');
          await stopCompleter.future;
          events.add('stop.end');
        }
        ..onSpeak = (String text, String _) async {
          events.add('speak:$text');
        };
      final _FakeClipPlayer player = _FakeClipPlayer();
      final LanguageCaller caller = LanguageCaller(
        speech: speech,
        player: player,
        language: _voiceFirst,
      );

      final Future<void> stopFuture = caller.stop();
      final Future<void> callFuture = caller.call(1);
      await Future<void>.delayed(Duration.zero);

      expect(events, <String>['stop.start']);
      expect(speech.canSpeakCalls, isEmpty);

      stopCompleter.complete();
      await Future.wait<void>(<Future<void>>[stopFuture, callFuture]);

      expect(events, <String>['stop.start', 'stop.end', 'speak:B, 1']);

      caller.dispose();
    });

    test('language change applies to the next call', () async {
      final _FakeSpeechEngine speech = _FakeSpeechEngine();
      final _FakeClipPlayer player = _FakeClipPlayer();
      final LanguageCaller caller = LanguageCaller(
        speech: speech,
        player: player,
        language: _voiceFirst,
      );

      await caller.call(1);
      caller.language = english;
      await caller.call(2);

      expect(speech.speakCalls, <({String text, String tag})>[
        (text: 'B, 1', tag: 'id-ID'),
        (text: 'B, 2', tag: 'en-US'),
      ]);

      caller.dispose();
    });

    test('a language with recordings and no voiceTag plays clips directly', () async {
      const AppLanguage hokkien = AppLanguage(
        code: 'nan',
        name: 'Hokkien',
        recordingsFolder: 'audio/nan',
        text: AppText(
          start: 'Start',
          stop: 'Stop',
          reset: 'Reset',
          timer: 'Timer',
          seconds: 'Seconds',
          setTimerFirst: 'Set timer',
          ok: 'OK',
          gameOver: 'Done',
          voiceMissing: 'Missing',
          history: 'History',
          mostCalled: 'Most called',
          mostCalledEmpty: 'Empty',
          language: 'Language',
          updateReady: 'Ready',
          updateAvailable: 'Available',
          updateFailed: 'Failed',
          install: 'Install',
          download: 'Download',
          retry: 'Retry',
          later: 'Later',
        ),
      );

      final _FakeSpeechEngine speech = _FakeSpeechEngine();
      final _FakeClipPlayer player = _FakeClipPlayer();
      final LanguageCaller caller = LanguageCaller(
        speech: speech,
        player: player,
        language: hokkien,
      );

      await caller.call(61);

      expect(speech.canSpeakCalls, isEmpty);
      expect(speech.speakCalls, isEmpty);
      expect(player.playedPaths, <String>['audio/nan/O61.mp3']);
      expect(caller.voiceMissing.value, isFalse);

      caller.dispose();
    });
  });
}
