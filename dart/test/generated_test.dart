import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:tiptap_render_html/src/allow_lists.g.dart';
import 'package:tiptap_render_html/src/content_types.g.dart';

Object? data(String name) =>
    jsonDecode(File('../data/$name.json').readAsStringSync());

const String regenerate = 'run `dart run tool/generate_data.dart` from dart/';

void main() {
  test('lib/src/allow_lists.g.dart matches data/allow-lists.json', () {
    expect(
      {
        'linkSchemes': linkSchemes,
        'imageSchemes': imageSchemes,
        'youtubeHosts': youtubeHosts,
        'imageStyleProperties': imageStyleProperties,
      },
      data('allow-lists'),
      reason: regenerate,
    );
  });

  test('lib/src/content_types.g.dart matches data/content-types.json', () {
    expect(
      {
        'nodeTypes': nodeTypes,
        'markTypes': markTypes,
        'emptyNodeTypes': emptyNodeTypes,
      },
      data('content-types'),
      reason: regenerate,
    );
  });

  test('an image style rule is "dimensions" or a list of keywords', () {
    for (final MapEntry(:key, :value) in imageStyleProperties.entries) {
      expect(value == 'dimensions' || value is List<String>, isTrue,
          reason: key);
    }
  });

  test('an empty node type is a node type', () {
    expect(nodeTypes, containsAll(emptyNodeTypes));
  });
}
