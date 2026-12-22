import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

class Pkce {
  static String verifier([Random? random]) {
    final Random randomSource = random ?? Random.secure();
    final List<int> bytes = List<int>.generate(
      32,
      (int index) => randomSource.nextInt(256),
    );
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  static String challenge(String verifier) => base64Url
      .encode(sha256.convert(ascii.encode(verifier)).bytes)
      .replaceAll('=', '');
}
