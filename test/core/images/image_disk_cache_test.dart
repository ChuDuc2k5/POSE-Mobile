import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/images/disk_cached_image.dart';
import 'package:pose_mobile/core/images/image_disk_cache.dart';

void main() {
  late Directory folder;
  late List<String> fetched;
  late Future<Uint8List> Function(String url) onFetch;
  final Uint8List photo = img.encodePng(img.Image(width: 3, height: 2));

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('terava_photos');
    fetched = <String>[];
    onFetch = (_) async => photo;
  });
  tearDown(() async => folder.delete(recursive: true));

  ImageDiskCache open({int maxBytes = 1000000, DateTime Function()? clock}) =>
      ImageDiskCache(
        directory: () async => folder,
        fetch: (String url) {
          fetched.add(url);
          return onFetch(url);
        },
        maxBytes: maxBytes,
        clock: clock,
      );

  List<File> files() => folder.listSync().whereType<File>().toList();

  test('a photo is still there after the app restarts', () async {
    final ImageDiskCache first = open();
    expect(await first.stored('a'), isNull);
    await first.download('a');
    await first.settled;
    expect(await open().stored('a'), photo);
    expect(await open().stored('b'), isNull);
    expect(files().single.path, isNot(endsWith('.part')));
  });

  test('the same photo shown twice is downloaded once', () async {
    final Completer<Uint8List> reply = Completer<Uint8List>();
    onFetch = (_) => reply.future;
    final ImageDiskCache cache = open();
    final Future<List<Uint8List>> both = Future.wait(<Future<Uint8List>>[
      cache.download('a'),
      cache.download('a'),
    ]);
    reply.complete(photo);
    expect(await both, <Uint8List>[photo, photo]);
    expect(fetched, <String>['a']);
    await cache.settled;
  });

  test('a failed download is not remembered', () async {
    onFetch = (_) async => throw const SocketException('offline');
    final ImageDiskCache cache = open();
    await expectLater(cache.download('a'), throwsA(isA<SocketException>()));
    onFetch = (_) async => photo;
    expect(await cache.download('a'), photo);
    await cache.settled;
  });

  test('photos still load when the disk cannot be used', () async {
    final ImageDiskCache cache = ImageDiskCache(
      directory: () async => throw const FileSystemException('no disk'),
      fetch: (_) async => photo,
    );
    expect(await cache.stored('a'), isNull);
    expect(await cache.download('a'), photo);
    await cache.settled;
  });

  test('the least recently used photos go first when space runs out', () async {
    DateTime now = DateTime(2026, 12, 1);
    onFetch = (_) async => Uint8List(200)..fillRange(0, 200, 1);
    final ImageDiskCache cache = open(maxBytes: 1000, clock: () => now);
    for (final String url in <String>['a', 'b', 'c', 'd', 'e']) {
      await cache.download(url);
      await cache.settled;
      now = now.add(const Duration(minutes: 1));
      await cache.stored(url);
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    now = now.add(const Duration(minutes: 1));
    await cache.stored('a');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    now = DateTime.now();
    await cache.download('f');
    await cache.settled;
    expect(
      files().fold<int>(0, (int sum, File f) => sum + f.lengthSync()),
      lessThanOrEqualTo(1000),
    );
    expect(await cache.stored('f'), isNotNull);
    expect(await cache.stored('a'), isNotNull);
    expect(await cache.stored('b'), isNull);
  });

  test('photos unused for a month are removed when the app starts', () async {
    final ImageDiskCache cache = open();
    await cache.download('a');
    await cache.settled;
    files().single.setLastModifiedSync(
      DateTime.now().subtract(const Duration(days: 31)),
    );
    final ImageDiskCache next = open();
    await next.stored('other');
    await next.settled;
    expect(files(), isEmpty);
  });

  Future<Object?> show(WidgetTester tester, ImageDiskCache cache) async {
    Object? failure;
    final Completer<void> done = Completer<void>();
    final ImageStream stream = DiskCachedImage(
      'a',
      cache: cache,
    ).resolve(ImageConfiguration.empty);
    stream.addListener(
      ImageStreamListener(
        (ImageInfo info, _) {
          info.dispose();
          if (!done.isCompleted) done.complete();
        },
        onError: (Object error, _) {
          failure = error;
          if (!done.isCompleted) done.complete();
        },
      ),
    );
    await done.future;
    await cache.settled;
    return failure;
  }

  testWidgets('shows a stored photo without a connection', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      expect(await show(tester, open()), isNull);
      onFetch = (_) async => throw const SocketException('offline');
      expect(await show(tester, open()), isNull);
      expect(fetched, <String>['a']);
    });
  });

  testWidgets('replaces a damaged file', (WidgetTester tester) async {
    await tester.runAsync(() async {
      expect(await show(tester, open()), isNull);
      files().single.writeAsBytesSync(<int>[1, 2, 3]);
      expect(await show(tester, open()), isNull);
      expect(fetched, hasLength(2));
      expect(files().single.readAsBytesSync(), photo);
    });
  });

  testWidgets('does not keep a reply that is not a photo', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      onFetch = (_) async => Uint8List.fromList('<html>'.codeUnits);
      final ImageDiskCache cache = open();
      expect(await show(tester, cache), isNotNull);
      expect(files(), isEmpty);
      onFetch = (_) async => photo;
      expect(await show(tester, cache), isNull);
    });
  });
}
