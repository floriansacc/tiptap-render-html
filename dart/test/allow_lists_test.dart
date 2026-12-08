import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:tiptap_render_html/src/allow_lists.g.dart';

void main() {
  test('lib/src/allow_lists.g.dart matches data/allow-lists.json', () {
    expect(
      {
        'linkSchemes': linkSchemes,
        'imageSchemes': imageSchemes,
        'youtubeHosts': youtubeHosts,
        'imageStyleProperties': imageStyleProperties,
      },
      jsonDecode(File('../data/allow-lists.json').readAsStringSync()),
      reason: 'run `dart run tool/generate_allow_lists.dart` from dart/',
    );
  });

  test('an image style rule is "dimensions" or a list of keywords', () {
    for (final MapEntry(:key, :value) in imageStyleProperties.entries) {
      expect(value == 'dimensions' || value is List<String>, isTrue,
          reason: key);
    }
  });
}
