import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'image_disk_cache.dart';

/// Like [NetworkImage], but looks on the phone first.
@immutable
class DiskCachedImage extends ImageProvider<DiskCachedImage> {
  DiskCachedImage(this.url, {ImageDiskCache? cache})
    : cache = cache ?? ImageDiskCache.shared;

  final String url;
  final ImageDiskCache cache;

  @override
  Future<DiskCachedImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<DiskCachedImage>(this);

  @override
  ImageStreamCompleter loadImage(
    DiskCachedImage key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(
    codec: _load(key, decode),
    scale: 1,
    debugLabel: url,
  );

  Future<ui.Codec> _load(
    DiskCachedImage key,
    ImageDecoderCallback decode,
  ) async {
    try {
      final Uint8List? stored = await cache.stored(url);
      if (stored != null) {
        try {
          return await _decode(stored, decode);
        } catch (_) {
          // A damaged file is replaced by a new download.
        }
      }
      try {
        return await _decode(await cache.download(url), decode);
      } catch (_) {
        // What was saved is not a photo, so it must not come back.
        await cache.settled;
        await cache.remove(url);
        rethrow;
      }
    } catch (_) {
      // Lets the photo be tried again the next time it is shown.
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
      rethrow;
    }
  }

  static Future<ui.Codec> _decode(
    Uint8List bytes,
    ImageDecoderCallback decode,
  ) async => decode(await ui.ImmutableBuffer.fromUint8List(bytes));

  @override
  bool operator ==(Object other) =>
      other is DiskCachedImage &&
      other.url == url &&
      identical(other.cache, cache);

  @override
  int get hashCode => Object.hash(url, cache);
}
