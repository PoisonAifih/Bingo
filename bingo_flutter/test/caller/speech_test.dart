import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:bingo_caller/caller/speech.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';

class _FakeAudioPlayer implements AudioPlayer {
  final StreamController<void> completeController =
      StreamController<void>.broadcast();
  final List<Source> sources = <Source>[];
  int resumeCount = 0;
  int stopCount = 0;

  Future<void> Function(Source source)? onSetSource;
  Future<void> Function()? onResume;
  Future<void> Function()? onStop;

  @override
  Stream<void> get onPlayerComplete => completeController.stream;

  @override
  Future<void> setSource(Source source) {
    sources.add(source);
    if (onSetSource != null) {
      return onSetSource!(source);
    }
    return Future<void>.value();
  }

  @override
  Future<void> resume() {
    resumeCount++;
    if (onResume != null) {
      return onResume!();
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

  @override
  Future<void> dispose() => completeController.close();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = MethodChannel('flutter_tts');

  late bool hangSpeak;
  late Object? speakResult;
  late Completer<Object?>? pendingSetLanguage;
  late List<String> methodsCalled;

  Future<void> emitPluginEvent(String method, [Object? arguments]) async {
    final ByteData data = const StandardMethodCodec().encodeMethodCall(
      MethodCall(method, arguments),
    );
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage('flutter_tts', data, (ByteData? _) {});
  }

  setUp(() {
    hangSpeak = false;
    speakResult = 1;
    pendingSetLanguage = null;
    methodsCalled = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      methodsCalled.add(call.method);
      switch (call.method) {
        case 'awaitSpeakCompletion':
        case 'stop':
          return 1;
        case 'setLanguage':
          if (pendingSetLanguage != null) {
            return pendingSetLanguage!.future;
          }
          return 1;
        case 'speak':
          if (hangSpeak) {
            return Completer<Object?>().future;
          }
          return speakResult;
        default:
          return null;
      }
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('TtsSpeechEngine', () {
    test('throws when error event fires while speak never returns', () async {
      hangSpeak = true;
      final TtsSpeechEngine engine = TtsSpeechEngine(tts: FlutterTts());

      final Future<void> speaking = engine.speak('B, 1', 'id-ID');
      final Future<void> expectation = expectLater(speaking, throwsStateError);
      await Future<void>.delayed(Duration.zero);

      await emitPluginEvent('speak.onError', 'engine failed');
      await expectation;
    });

    test('completes when stop() is called while speak never returns', () async {
      hangSpeak = true;
      final TtsSpeechEngine engine = TtsSpeechEngine(tts: FlutterTts());

      final Future<void> speaking = engine.speak('B, 2', 'id-ID');
      await Future<void>.delayed(Duration.zero);

      await engine.stop();
      await expectLater(speaking, completes);
    });

    test('throws when speak returns 0', () async {
      speakResult = 0;
      final TtsSpeechEngine engine = TtsSpeechEngine(tts: FlutterTts());

      await expectLater(engine.speak('B, 3', 'id-ID'), throwsStateError);
    });

    test('completes when speak returns 1', () async {
      speakResult = 1;
      final TtsSpeechEngine engine = TtsSpeechEngine(tts: FlutterTts());

      await expectLater(engine.speak('B, 4', 'id-ID'), completes);
    });

    test('ignores plugin events when no utterance is active', () async {
      final TtsSpeechEngine engine = TtsSpeechEngine(tts: FlutterTts());

      await emitPluginEvent('speak.onError', 'stale error');
      await emitPluginEvent('speak.onComplete');
      await expectLater(engine.speak('B, 5', 'id-ID'), completes);
    });

    test('stop() while setLanguage is pending never sends speak and completes', () async {
      pendingSetLanguage = Completer<Object?>();
      final TtsSpeechEngine engine = TtsSpeechEngine(tts: FlutterTts());

      final Future<void> speaking = engine.speak('B, 6', 'id-ID');
      await Future<void>.delayed(Duration.zero);

      await engine.stop();
      pendingSetLanguage!.complete(1);

      await expectLater(speaking, completes);
      expect(methodsCalled, isNot(contains('speak')));
    });

    test('late speak.onCancel does not complete the active utterance', () async {
      hangSpeak = true;
      final TtsSpeechEngine engine = TtsSpeechEngine(tts: FlutterTts());

      bool done = false;
      final Future<void> speaking = engine.speak('B, 7', 'id-ID').then((_) {
        done = true;
      });
      await Future<void>.delayed(Duration.zero);

      await emitPluginEvent('speak.onCancel');
      await Future<void>.delayed(Duration.zero);
      expect(done, isFalse);

      await engine.stop();
      await speaking;
      expect(done, isTrue);
    });
  });

  group('AssetClipPlayer', () {
    test('stop() while setSource is pending never calls resume', () async {
      final Completer<void> setSourceCompleter = Completer<void>();
      final _FakeAudioPlayer fake = _FakeAudioPlayer()
        ..onSetSource = (Source _) => setSourceCompleter.future;
      final AssetClipPlayer player = AssetClipPlayer(player: fake);

      final Future<void> playing = player.play('audio/id/B1.mp3');
      await Future<void>.delayed(Duration.zero);

      await player.stop();
      setSourceCompleter.complete();

      await expectLater(playing, completes);
      expect(fake.resumeCount, 0);
      await player.dispose();
    });

    test('normal play completes on onPlayerComplete', () async {
      final _FakeAudioPlayer fake = _FakeAudioPlayer();
      final AssetClipPlayer player = AssetClipPlayer(player: fake);

      bool done = false;
      final Future<void> playing = player.play('audio/id/B1.mp3').then((_) {
        done = true;
      });
      await Future<void>.delayed(Duration.zero);

      expect(fake.resumeCount, 1);
      expect(done, isFalse);

      fake.completeController.add(null);
      await playing;

      expect(done, isTrue);
      expect(fake.completeController.hasListener, isFalse);
      await player.dispose();
    });

    test('stop() completes a waiting play', () async {
      final _FakeAudioPlayer fake = _FakeAudioPlayer();
      final AssetClipPlayer player = AssetClipPlayer(player: fake);

      final Future<void> playing = player.play('audio/id/B2.mp3');
      await Future<void>.delayed(Duration.zero);

      await player.stop();
      await expectLater(playing, completes);
      expect(fake.stopCount, 1);
      expect(fake.completeController.hasListener, isFalse);
      await player.dispose();
    });

    test('setSource error is thrown', () async {
      final _FakeAudioPlayer fake = _FakeAudioPlayer()
        ..onSetSource = (Source _) async {
          throw StateError('missing asset');
        };
      final AssetClipPlayer player = AssetClipPlayer(player: fake);

      await expectLater(
        player.play('audio/id/missing.mp3'),
        throwsStateError,
      );
      expect(fake.resumeCount, 0);
      expect(fake.completeController.hasListener, isFalse);
      await player.dispose();
    });
  });
}
