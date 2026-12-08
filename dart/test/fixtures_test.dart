// The cases of fixtures/*.json, shared with the JS package
// (test/fixtures.test.js). `dart test` runs from dart/.
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:tiptap_render_html/tiptap_render_html.dart';

Object? fixture(String name) =>
    jsonDecode(File('../fixtures/$name.json').readAsStringSync());

List<Map<String, dynamic>> cases(Object? fixture) =>
    ((fixture is Map ? fixture['cases'] : fixture) as List)
        .cast<Map<String, dynamic>>();

// a readable test name: JSON keeps "\t", "\u0001"… visible
String label(Map<String, dynamic> c) =>
    c['description'] as String? ?? jsonEncode(c['input']);

String? argbHex(int? color) => color?.toRadixString(16).padLeft(8, '0');

void main() {
  group('positive numbers', () {
    for (final c in cases(fixture('positive-numbers'))) {
      test(label(c), () {
        expect(RichTextValues.positiveNumber(c['input']), c['expected']);
      });
    }

    // not in the fixtures: JSON has no NaN or infinity
    test('NaN and infinity', () {
      expect(RichTextValues.positiveNumber(double.nan), isNull);
      expect(RichTextValues.positiveNumber(double.infinity), isNull);
    });
  });

  group('urls', () {
    final Map<String, dynamic> urls = fixture('urls') as Map<String, dynamic>;
    final Uri base = Uri.parse(urls['base'] as String);

    for (final c in cases(urls)) {
      test(label(c), () {
        final Uri? link = RichTextValues.url(
          c['input'],
          schemes: RichTextValues.linkSchemes,
          base: () => base,
        );
        final Uri? image = RichTextValues.url(
          c['input'],
          schemes: RichTextValues.imageSchemes,
          base: () => base,
          allowDataImage: true,
        );
        expect(link?.toString(), c['link'], reason: 'link');
        expect(image?.toString(), c['image'], reason: 'image');
      });
    }

    test('base is only read for a relative url', () {
      expect(
        RichTextValues.url(
          'https://pub.dev',
          schemes: RichTextValues.linkSchemes,
          base: () => throw StateError('base read'),
        ),
        Uri.parse('https://pub.dev'),
      );
    });
  });

  group('youtube video ids', () {
    for (final c in cases(fixture('youtube'))) {
      test(label(c), () {
        expect(RichTextValues.youtubeVideoId(c['input']), c['expected']);
      });
    }
  });

  group('image styles', () {
    for (final c in cases(fixture('image-styles'))) {
      test(label(c), () {
        expect(RichTextValues.imageStyle(c['input']), c['expected']);
      });
    }
  });

  group('colors', () {
    for (final c in cases(fixture('colors'))) {
      test(label(c), () {
        expect(argbHex(RichTextValues.color(c['input'])), c['expected']);
      });
    }
  });

  group('hasVisibleContent', () {
    for (final c in cases(fixture('visible-content'))) {
      test(label(c), () {
        expect(hasVisibleContent(c['input']), c['expected']);
      });
    }
  });

  group('extractImageUrls', () {
    for (final c in cases(fixture('image-urls'))) {
      test(label(c), () {
        expect(extractImageUrls(c['input']), c['expected']);
      });
    }
  });
}
