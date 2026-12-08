import 'content_types.g.dart' as content_types;

/// The node and mark types of the Tiptap JSON a renderer handles: those of
/// the editor extensions (`tiptap-render-html/editor`), and the admin's
/// `imageUpload` placeholder (data/content-types.json).
///
/// The JS renderer handles exactly these. A Flutter renderer can test that
/// it handles each of them, to learn about a new one from a failing test
/// rather than from a blank in the app.
abstract final class RichTextSchema {
  /// The node types a renderer handles.
  static const List<String> nodeTypes = content_types.nodeTypes;

  /// The mark types a renderer handles.
  static const List<String> markTypes = content_types.markTypes;
}
