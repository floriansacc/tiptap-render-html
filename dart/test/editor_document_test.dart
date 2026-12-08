// fixtures/editor-document.json holds one of each node and mark of the
// editor extensions (the JS test checks it against their schema): a renderer
// relying on RichTextSchema must find every one of them there.
// The JS side runs the same document in test/editor.test.js.
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:tiptap_render_html/tiptap_render_html.dart';

void main() {
  final Map<String, dynamic> fixture =
      jsonDecode(File('../fixtures/editor-document.json').readAsStringSync())
          as Map<String, dynamic>;
  final Object? document = fixture['document'];

  final Set<String> nodes = {};
  final Set<String> marks = {};
  void visit(Object? node) {
    if (node is! Map) return;
    nodes.add(node['type'] as String);
    for (final Object? mark in node['marks'] as List? ?? const []) {
      marks.add((mark as Map)['type'] as String);
    }
    (node['content'] as List? ?? const []).forEach(visit);
  }

  visit(document);

  test('every node type of the editor is handled', () {
    expect(
      nodes.difference(RichTextSchema.nodeTypes.toSet()),
      isEmpty,
      reason: 'node types missing from data/content-types.json',
    );
  });

  test('every mark type of the editor is handled', () {
    expect(
      marks.difference(RichTextSchema.markTypes.toSet()),
      isEmpty,
      reason: 'mark types missing from data/content-types.json',
    );
  });

  test('the images and the visible content', () {
    expect(extractImageUrls(document), fixture['imageUrls']);
    expect(hasVisibleContent(document), isTrue);
  });

  // the values of the document pass the checks, like on the web
  test('the values of the document', () {
    final List contents = (document as Map)['content'] as List;
    Map attrsOf(String type) =>
        (contents.firstWhere((n) => (n as Map)['type'] == type) as Map)['attrs']
            as Map;

    expect(
      RichTextValues.youtubeVideoId(attrsOf('youtube')['src']),
      'dQw4w9WgXcQ',
    );
    expect(RichTextValues.positiveNumber(attrsOf('youtube')['start']), 12);
    expect(
      RichTextValues.imageStyle(attrsOf('imageResize')['containerStyle']),
      {'width': '300px', 'height': 'auto', 'margin': '0 auto'},
    );
    expect(
      RichTextValues.imageStyle(attrsOf('imageResize')['wrapperStyle']),
      {'display': 'flex', 'margin': '0'},
    );
  });
}
