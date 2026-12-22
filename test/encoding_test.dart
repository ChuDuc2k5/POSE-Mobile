import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'all lib Dart sources are UTF-8 without mojibake or Unicode escapes',
    () {
      final RegExp forbidden = RegExp(
        r'\u00c3[\u0080-\u00bf\u0192]|\u00e1[\u00ba\u00bb]|\u00e2\u20ac|\\u(?:0[01]|1e)[0-9a-fA-F]{2}',
      );
      final List<String> failures = <String>[];
      for (final File file
          in Directory('lib')
              .listSync(recursive: true)
              .whereType<File>()
              .where((File value) => value.path.endsWith('.dart'))) {
        final String source = file.readAsStringSync();
        final Match? match = forbidden.firstMatch(source);
        if (match != null) {
          failures.add('${file.path}: ${match.group(0)}');
        }
      }
      expect(failures, isEmpty, reason: failures.join('\n'));
    },
  );
}
