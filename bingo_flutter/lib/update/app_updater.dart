import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Where the newest release is described. Drafts and pre-releases are skipped
/// by GitHub. Can be replaced with --dart-define=UPDATE_URL=... for testing.
const String _latestReleaseUrl = String.fromEnvironment(
  'UPDATE_URL',
  defaultValue:
      'https://api.github.com/repos/PoisonAifih/Bingo/releases/latest',
);

enum UpdateStage {
  /// On mobile data: ask before downloading.
  askDownload,

  /// The download or install the user asked for did not work.
  failed,

  /// Downloaded and checked, waiting for the user to install it.
  ready,
}

class UpdateOffer {
  const UpdateOffer(this.version, this.megabytes, this.stage);

  final String version;
  final int megabytes;
  final UpdateStage stage;
}

class Release {
  const Release({
    required this.version,
    required this.url,
    required this.size,
    required this.sha256,
  });

  final String version;
  final Uri url;
  final int size;
  final String sha256;

  /// Reads GitHub's answer. Null when it has no app file that can be checked.
  static Release? fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final Object? tag = json['tag_name'];
    final Object? assets = json['assets'];
    if (tag is! String || assets is! List<Object?>) return null;
    final String version = tag.startsWith('v') ? tag.substring(1) : tag;
    if (_versionParts(version) == null) return null;

    for (final Object? asset in assets) {
      if (asset
          case {
            'name': final String name,
            'browser_download_url': final String url,
            'size': final int size,
            'digest': final String digest,
          } when name.endsWith('.apk') && digest.startsWith('sha256:')) {
        return Release(
          version: version,
          url: Uri.parse(url),
          size: size,
          sha256: digest.substring('sha256:'.length).toLowerCase(),
        );
      }
    }
    return null;
  }
}

List<int>? _versionParts(String version) {
  if (!RegExp(r'^\d+\.\d+\.\d+$').hasMatch(version)) return null;
  return version.split('.').map(int.parse).toList();
}

bool isNewerVersion(String candidate, String current) {
  final List<int>? a = _versionParts(candidate);
  final List<int>? b = _versionParts(current);
  if (a == null || b == null) return false;
  for (int i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return false;
}

typedef DeviceInfo = ({String version, bool metered, String folder});

/// The parts that need Android itself.
abstract interface class UpdateDevice {
  Future<DeviceInfo> info();
  Future<void> install(String path);
}

class AndroidUpdateDevice implements UpdateDevice {
  static const MethodChannel _channel = MethodChannel('bingo/updates');

  @override
  Future<DeviceInfo> info() async {
    final Map<String, Object?> map =
        (await _channel.invokeMapMethod<String, Object?>('info'))!;
    return (
      version: map['version']! as String,
      metered: map['metered']! as bool,
      folder: map['folder']! as String,
    );
  }

  @override
  Future<void> install(String path) =>
      _channel.invokeMethod<void>('install', path);
}

abstract interface class ReleaseSource {
  Future<Object?> latest();
  Future<void> download(Uri url, File target);
}

class HttpReleaseSource implements ReleaseSource {
  static const Duration _timeout = Duration(seconds: 30);

  Future<T> _get<T>(
    Uri url,
    Future<T> Function(HttpClientResponse response) read,
  ) async {
    final HttpClient client = HttpClient()..connectionTimeout = _timeout;
    try {
      final HttpClientRequest request = await client.getUrl(url);
      final HttpClientResponse response =
          await request.close().timeout(_timeout);
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Status ${response.statusCode}', uri: url);
      }
      return await read(response);
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<Object?> latest() => _get(
        Uri.parse(_latestReleaseUrl),
        (HttpClientResponse response) async => jsonDecode(
          await response.timeout(_timeout).transform(utf8.decoder).join(),
        ),
      );

  @override
  Future<void> download(Uri url, File target) => _get(
        url,
        (HttpClientResponse response) =>
            // The timeout is per chunk, so a slow download is fine but a
            // stalled one ends.
            response.timeout(_timeout).pipe(target.openWrite()),
      );
}

/// Looks for a newer release, downloads it and offers it to the user.
/// Checks that fail (no internet, for example) are silent and tried again later.
class AppUpdater extends ChangeNotifier {
  AppUpdater({
    required this._device,
    required this._source,
    this._now = DateTime.now,
  });

  static const Duration checkInterval = Duration(hours: 1);

  final UpdateDevice _device;
  final ReleaseSource _source;
  final DateTime Function() _now;

  UpdateOffer? _offer;
  Release? _release;
  File? _file;
  DateTime? _lastCheck;
  String? _dismissedVersion;
  bool _installing = false;
  bool _busy = false;
  bool _disposed = false;

  /// What to ask the user, or null when there is nothing to ask.
  UpdateOffer? get offer => _offer;

  /// Called when the app opens and each time the user returns to it.
  Future<void> check() async {
    if (_installing && !_busy) {
      // A finished install closes the app, so being back here means it was
      // cancelled, or Android first sent the user to its settings.
      _installing = false;
      _setOffer(UpdateStage.ready);
      return;
    }
    final DateTime now = _now();
    final DateTime? last = _lastCheck;
    if (_busy ||
        _offer != null ||
        (last != null && now.difference(last) < checkInterval)) {
      return;
    }
    _busy = true;
    try {
      final DeviceInfo info = await _device.info();
      final Release? release = Release.fromJson(await _source.latest());
      _lastCheck = now;

      final Directory folder = Directory(info.folder);
      if (release == null || !isNewerVersion(release.version, info.version)) {
        // Up to date: remove the file the last update was installed from.
        if (folder.existsSync()) await folder.delete(recursive: true);
        return;
      }
      if (release.version == _dismissedVersion) return;

      _release = release;
      _file = File('${folder.path}/bingo-${release.version}.apk');
      if (await _isIntact(_file!, release)) {
        _setOffer(UpdateStage.ready);
      } else if (info.metered) {
        _setOffer(UpdateStage.askDownload);
      } else {
        await _download();
        _setOffer(UpdateStage.ready);
      }
    } catch (error) {
      _lastCheck = null;
      debugPrint('Update check failed: $error');
    } finally {
      _busy = false;
    }
  }

  /// The user said yes: download, retry or install, whichever is next.
  Future<void> accept() async {
    if (_offer == null || _busy) return;
    _busy = true;
    _setOffer(null);
    try {
      if (await _isIntact(_file!, _release!)) {
        await _device.install(_file!.path);
        _installing = true;
      } else {
        await _download();
        _setOffer(UpdateStage.ready);
      }
    } catch (error) {
      debugPrint('Update failed: $error');
      _setOffer(UpdateStage.failed);
    } finally {
      _busy = false;
    }
  }

  /// The user said "later": ask again the next time the app starts.
  void dismiss() {
    if (_offer == null) return;
    _dismissedVersion = _offer!.version;
    _setOffer(null);
  }

  Future<void> _download() async {
    final File file = _file!;
    final Directory folder = file.parent;
    if (folder.existsSync()) await folder.delete(recursive: true);
    await folder.create(recursive: true);

    final File partial = File('${file.path}.part');
    await _source.download(_release!.url, partial);
    if (!await _isIntact(partial, _release!)) {
      await partial.delete();
      throw const FormatException('The downloaded file is damaged');
    }
    await partial.rename(file.path);
  }

  Future<bool> _isIntact(File file, Release release) async {
    if (!file.existsSync() || await file.length() != release.size) {
      return false;
    }
    final Digest digest = await sha256.bind(file.openRead()).first;
    return digest.toString() == release.sha256;
  }

  void _setOffer(UpdateStage? stage) {
    if (_disposed) return;
    final Release? release = _release;
    _offer = stage == null || release == null
        ? null
        : UpdateOffer(
            release.version,
            (release.size / 1000000).ceil(),
            stage,
          );
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
