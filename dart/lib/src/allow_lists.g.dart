// GENERATED from data/allow-lists.json, do not edit.
// Run `dart run tool/generate_allow_lists.dart` from dart/.

/// The schemes of a link href.
const List<String> linkSchemes = <String>['http', 'https', 'mailto', 'tel'];

/// The schemes of an image src.
const List<String> imageSchemes = <String>['http', 'https'];

/// The hosts of a YouTube video url.
const List<String> youtubeHosts = <String>[
  'youtube.com',
  'www.youtube.com',
  'm.youtube.com',
  'youtu.be',
  'youtube-nocookie.com',
  'www.youtube-nocookie.com'
];

/// The properties of a resize image style: `"dimensions"`, or the
/// allowed keywords.
const Map<String, Object> imageStyleProperties = {
  'width': 'dimensions',
  'height': 'dimensions',
  'max-width': 'dimensions',
  'display': <String>['block', 'inline-block', 'inline', 'flex'],
  'float': <String>['left', 'right', 'none'],
  'margin': 'dimensions',
  'margin-top': 'dimensions',
  'margin-right': 'dimensions',
  'margin-bottom': 'dimensions',
  'margin-left': 'dimensions',
  'padding': 'dimensions',
  'padding-top': 'dimensions',
  'padding-right': 'dimensions',
  'padding-bottom': 'dimensions',
  'padding-left': 'dimensions',
};
