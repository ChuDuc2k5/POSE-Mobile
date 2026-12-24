import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

typedef ImageFetch = Future<Uint8List> Function(String url);

/// Keeps public listing photos on the phone, so they show at once next time
/// and without a connection. Private pictures must not go through here.
///
/// The disk is only a shortcut: when it fails, photos still load normally.
class ImageDiskCache {
  ImageDiskCache({
    Future<Directory> Function()? directory,
    ImageFetch? fetch,
    this.maxBytes = 80 * 1024 * 1024,
    this.maxUnused = const Duration(days: 30),
    DateTime Function()? clock,
  }) : _directory = directory ?? _defaultDirectory,
       _fetch = fetch ?? _download,
       _clock = clock ?? DateTime.now;

  static final ImageDiskCache shared = ImageDiskCache();

  final int maxBytes;
  final Duration maxUnused;
  final Future<Directory> Function() _directory;
  final ImageFetch _fetch;
  final DateTime Function() _clock;
  final Map<String, Future<Uint8List>> _downloads =
      <String, Future<Uint8List>>{};
  Future<Directory?>? _opened;
  Future<void> _writes = Future<void>.value();
  int _writtenSincePrune = 0;

  /// Waits until files being saved are on disk.
  Future<void> get settled => _writes;

  /// The stored photo, or null when it has to be downloaded.
  Future<Uint8List?> stored(String url) async {
    try {
      final File? file = await _file(url);
      if (file == null || !await file.exists()) return null;
      final Uint8List bytes = await file.readAsBytes();
      if (bytes.isEmpty) return null;
      unawaited(_touch(file));
      return bytes;
    } catch (_) {
      return null;
    }
  }

  /// Downloads once even when several widgets show the same photo.
  Future<Uint8List> download(String url) {
    return _downloads[url] ??= () async {
      try {
        final Uint8List bytes = await _fetch(url);
        _writes = _writes.then((_) => _save(url, bytes));
        return bytes;
      } finally {
        // A block body: returning the removed future would wait for itself.
        unawaited(_downloads.remove(url));
      }
    }();
  }

  Future<void> remove(String url) async {
    try {
      await (await _file(url))?.delete();
    } catch (_) {
      // Already gone.
    }
  }

  Future<void> _save(String url, Uint8List bytes) async {
    if (bytes.isEmpty || bytes.length > maxBytes ~/ 4) return;
    try {
      final File? file = await _file(url);
      if (file == null) return;
      // Renaming keeps a half-written file from ever being read.
      final File part = File('${file.path}.part');
      await part.writeAsBytes(bytes, flush: true);
      await part.rename(file.path);
      _writtenSincePrune += bytes.length;
      if (_writtenSincePrune > maxBytes ~/ 10) {
        _writtenSincePrune = 0;
        await _prune(file.parent);
      }
    } catch (_) {
      // A full or unavailable disk only means no shortcut next time.
    }
  }

  Future<void> _touch(File file) async {
    try {
      await file.setLastModified(_clock());
    } catch (_) {
      // Only the order of removal depends on it.
    }
  }

  /// Removes photos unused for a long time, then the least recently used ones.
  Future<void> _prune(Directory folder) async {
    final List<(File, FileStat)> files = <(File, FileStat)>[];
    await for (final FileSystemEntity entry in folder.list()) {
      if (entry is File) files.add((entry, await entry.stat()));
    }
    files.sort((a, b) => b.$2.modified.compareTo(a.$2.modified));
    final DateTime oldest = _clock().subtract(maxUnused);
    int total = 0;
    for (final (File file, FileStat stat) in files) {
      total += stat.size;
      if (total <= maxBytes && stat.modified.isAfter(oldest)) continue;
      total -= stat.size;
      try {
        await file.delete();
      } catch (_) {
        // Tried again at the next clean-up.
      }
    }
  }

  Future<File?> _file(String url) async {
    final Directory? folder = await (_opened ??= _open());
    return folder == null
        ? null
        : File('${folder.path}/${sha256.convert(utf8.encode(url))}');
  }

  Future<Directory?> _open() async {
    try {
      final Directory folder = await _directory();
      await folder.create(recursive: true);
      _writes = _writes.then((_) => _prune(folder)).catchError((Object _) {});
      return folder;
    } catch (_) {
      return null;
    }
  }

  static Future<Directory> _defaultDirectory() async => Directory(
    '${(await getApplicationCacheDirectory()).path}/listing_photos',
  );

  static final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 30);

  static Future<Uint8List> _download(String url) async {
    final Uri uri = Uri.parse(url);
    final HttpClientResponse response = await (await _client.getUrl(uri))
        .close();
    final BytesBuilder bytes = BytesBuilder(copy: false);
    await response.forEach(bytes.add);
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('Status ${response.statusCode}', uri: uri);
    }
    return bytes.takeBytes();
  }
}
