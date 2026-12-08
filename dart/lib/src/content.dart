// Helpers on a whole Tiptap JSON tree (as given by `jsonDecode`), like the
// `hasVisibleContent` and `extractImageUrls` exports of the JS package.

// nodes that are empty when they have no children: containers, line break,
// and the pending upload placeholder
const List<String> _nonContentNodeTypes = [
  'doc',
  'paragraph',
  'heading',
  'blockquote',
  'bulletList',
  'orderedList',
  'listItem',
  'codeBlock',
  'hardBreak',
  'imageUpload',
];

/// True if the Tiptap JSON has visible content (non blank text, image,
/// youtube, horizontal rule…). Empty paragraphs, headings, lists, hard breaks
/// and pending `imageUpload` placeholders don't count.
///
/// `attrs` can't be used as a signal: TextAlign adds `{textAlign: null}` to
/// every paragraph, even empty ones.
bool hasVisibleContent(Object? node) {
  if (node is! Map) return false;

  if (node['type'] == 'text') {
    final Object? text = node['text'];
    return text is String && text.trim().isNotEmpty;
  }

  final Object? content = node['content'];
  if (content is List && content.isNotEmpty) {
    return content.any(hasVisibleContent);
  }

  return !_nonContentNodeTypes.contains(node['type']);
}

/// The `src` of every image (`image`, `imageResize`) of the Tiptap JSON, in
/// document order, as stored: not checked like when rendered.
List<String> extractImageUrls(Object? node) {
  final List<String> urls = [];

  void visit(Object? node) {
    if (node is! Map) return;

    final Object? attrs = node['attrs'];
    final Object? src = attrs is Map ? attrs['src'] : null;
    if ((node['type'] == 'image' || node['type'] == 'imageResize') &&
        src is String &&
        src.isNotEmpty) {
      urls.add(src);
    }

    final Object? content = node['content'];
    if (content is List) content.forEach(visit);
  }

  visit(node);
  return urls;
}
