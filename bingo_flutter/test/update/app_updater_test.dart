import 'dart:io';

import 'package:bingo_caller/update/app_updater.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

final List<int> _apk = List<int>.generate(5000, (int i) => i % 251);

Map<String, Object?> _release(String tag, {String? digest}) =>
    <String, Object?>{
      'tag_name': tag,
      'assets': <Object?>[
        <String, Object?>{
          'name': 'notes.txt',
          'browser_download_url': 'https://example.com/notes.txt',
          'size': 1,
          'digest': 'sha256:00',
        },
        <String, Object?>{
          'name': 'Bingo.apk',
          'browser_download_url': 'https://example.com/Bingo.apk',
          'size': _apk.length,
          'digest': digest ?? 'sha256:${sha256.convert(_apk)}',
        },
      ],
    };

class _FakeDevice implements UpdateDevice {
  _FakeDevice(this.folder);

  final String folder;
  bool metered = false;
  bool installFails = false;
  final List<String> installed = <String>[];

  @override
  Future<DeviceInfo> info() async =>
      (version: '0.2.0', metered: metered, folder: folder);

  @override
  Future<void> install(String path) async {
    if (installFails) throw StateError('no installer');
    installed.add(path);
  }
}

class _FakeSource implements ReleaseSource {
  Object? release = _release('v0.3.0');
  List<int> bytes = _apk;
  bool offline = false;
  int checks = 0;
  int downloads = 0;

  @override
  Future<Object?> latest() async {
    checks++;
    if (offline) throw const SocketException('offline');
    return release;
  }

  @override
  Future<void> download(Uri url, File target) async {
    downloads++;
    if (offline) throw const SocketException('offline');
    await target.writeAsBytes(bytes);
  }
}

void main() {
  late Directory root;
  late _FakeDevice device;
  late _FakeSource source;
  late DateTime now;
  late AppUpdater updater;

  AppUpdater create() =>
      AppUpdater(device: device, source: source, now: () => now);

  setUp(() {
    root = Directory.systemTemp.createTempSync('bingo_update_test');
    device = _FakeDevice('${root.path}/updates');
    source = _FakeSource();
    now = DateTime(2026);
    updater = create();
  });

  tearDown(() {
    updater.dispose();
    root.deleteSync(recursive: true);
  });

  test('versions are compared as numbers', () {
    expect(isNewerVersion('0.10.0', '0.9.9'), isTrue);
    expect(isNewerVersion('1.0.0', '0.9.9'), isTrue);
    expect(isNewerVersion('0.2.0', '0.2.0'), isFalse);
    expect(isNewerVersion('0.1.9', '0.2.0'), isFalse);
    expect(isNewerVersion('nightly', '0.2.0'), isFalse);
  });

  test('a release without a checkable app file is ignored', () {
    expect(Release.fromJson(null), isNull);
    expect(Release.fromJson(<String, Object?>{'message': 'Not Found'}), isNull);
    expect(Release.fromJson(_release('v0.3.0', digest: 'md5:1')), isNull);
    expect(Release.fromJson(_release('v0.3.0'))!.url.path, '/Bingo.apk');
  });

  test('on Wi-Fi a new release downloads by itself, then installs', () async {
    await updater.check();
    expect(updater.offer!.stage, UpdateStage.ready);
    expect(updater.offer!.version, '0.3.0');
    expect(device.installed, isEmpty);

    await updater.accept();
    expect(File(device.installed.single).readAsBytesSync(), _apk);
    expect(updater.offer, isNull);
  });

  test('coming back without installing offers it again, until later',
      () async {
    await updater.check();
    await updater.accept();
    await updater.check();
    expect(updater.offer!.stage, UpdateStage.ready);
    expect(source.checks, 1);

    updater.dismiss();
    await updater.check();
    expect(updater.offer, isNull);
  });

  test('on mobile data it asks before downloading', () async {
    device.metered = true;
    await updater.check();
    expect(updater.offer!.stage, UpdateStage.askDownload);
    expect(source.downloads, 0);

    await updater.accept();
    expect(source.downloads, 1);
    expect(updater.offer!.stage, UpdateStage.ready);
  });

  test('nothing is offered when up to date, and old files go', () async {
    Directory(device.folder).createSync();
    File('${device.folder}/bingo-0.2.0.apk').writeAsBytesSync(_apk);
    source.release = _release('v0.2.0');
    await updater.check();
    expect(updater.offer, isNull);
    expect(source.downloads, 0);
    expect(Directory(device.folder).existsSync(), isFalse);
  });

  test('a damaged download is never offered', () async {
    source.bytes = List<int>.filled(_apk.length, 7);
    await updater.check();
    expect(updater.offer, isNull);
    expect(Directory(device.folder).listSync(), isEmpty);
  });

  test('offline is silent and the next check tries again', () async {
    source.offline = true;
    await updater.check();
    expect(updater.offer, isNull);

    source.offline = false;
    await updater.check();
    expect(updater.offer!.stage, UpdateStage.ready);
  });

  test('checks at most once an hour', () async {
    source.release = _release('v0.2.0');
    await updater.check();
    await updater.check();
    expect(source.checks, 1);

    now = now.add(AppUpdater.checkInterval);
    await updater.check();
    expect(source.checks, 2);
  });

  test('later waits for the next start, without downloading again', () async {
    await updater.check();
    updater.dismiss();
    now = now.add(AppUpdater.checkInterval);
    await updater.check();
    expect(updater.offer, isNull);

    final AppUpdater restarted = create();
    addTearDown(restarted.dispose);
    await restarted.check();
    expect(restarted.offer!.stage, UpdateStage.ready);
    expect(source.downloads, 1);
  });

  test('a failed download or install can be retried', () async {
    device.metered = true;
    await updater.check();
    source.offline = true;
    await updater.accept();
    expect(updater.offer!.stage, UpdateStage.failed);

    source.offline = false;
    await updater.accept();
    expect(updater.offer!.stage, UpdateStage.ready);

    device.installFails = true;
    await updater.accept();
    expect(updater.offer!.stage, UpdateStage.failed);

    device.installFails = false;
    await updater.accept();
    expect(device.installed, hasLength(1));
  });
}
