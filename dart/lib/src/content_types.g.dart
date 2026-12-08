// GENERATED from data/content-types.json, do not edit.
// Run `dart run tool/generate_data.dart` from dart/.

/// The node types a renderer handles.
const List<String> nodeTypes = <String>[
  'doc',
  'paragraph',
  'text',
  'heading',
  'blockquote',
  'bulletList',
  'orderedList',
  'listItem',
  'codeBlock',
  'hardBreak',
  'horizontalRule',
  'image',
  'imageResize',
  'youtube',
  'imageUpload'
];

/// The mark types a renderer handles.
const List<String> markTypes = <String>[
  'bold',
  'italic',
  'underline',
  'strike',
  'code',
  'link',
  'textStyle'
];

/// The node types that are empty without children:
/// containers, line break, the pending upload placeholder.
const List<String> emptyNodeTypes = <String>[
  'doc',
  'paragraph',
  'heading',
  'blockquote',
  'bulletList',
  'orderedList',
  'listItem',
  'codeBlock',
  'hardBreak',
  'imageUpload'
];
