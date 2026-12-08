# tiptap-render-html

Render Tiptap JSON content to HTML, and check its values the same way from Dart / Flutter.

- the JS package (repository root): renders the Tiptap JSON to sanitized HTML
- the Dart package ([`dart/`](dart)): the same value checks, for a Flutter renderer of the same JSON. Pure Dart, no Flutter dependency

Both read their allow-lists (link and image schemes, YouTube hosts, image style properties) from [`data/allow-lists.json`](data/allow-lists.json), and run the same test cases from [`fixtures/`](fixtures).

## JS

### Install

```sh
npm install floriansacc/tiptap-render-html#1.3.0
```

### Usage

```ts
import { renderBlogContent } from "tiptap-render-html";

const html = renderBlogContent(
  JSON.stringify({
    type: "doc",
    content: [
      {
        type: "paragraph",
        content: [{ type: "text", text: "Hello Tiptap" }],
      },
    ],
  }),
);
```

### API

#### `renderBlogContent(json)`

Parses a Tiptap JSON string and renders it to HTML. An `orderedList` with a `start` other than 1 renders `<ol start="...">`.

#### `extractImageUrls(node)`

Returns the `src` of every `image` and `imageResize` node in a parsed Tiptap node tree, as stored.

#### `hasVisibleContent(node)`

Returns `true` if a parsed Tiptap node tree has visible content (non-blank text, image, YouTube embed, horizontal rule...). Empty paragraphs, headings, lists, hard breaks and pending `imageUpload` placeholders don't count.

## Dart / Flutter

### Install

The package is in the `dart/` folder of this repository. In `pubspec.yaml`:

```yaml
dependencies:
  tiptap_render_html:
    git:
      url: https://github.com/floriansacc/tiptap-render-html.git
      path: dart
      ref: 1.3.0
```

`ref` is a tag (or a branch / commit) of this repository: pin it, so the checks only change when you bump it.

### Usage

```dart
import 'package:tiptap_render_html/tiptap_render_html.dart';

final Uri site = Uri.parse('https://example.com');

// a link href: null for a blocked scheme (javascript:...), a relative url resolved against the base
final Uri? href = RichTextValues.url(
  attrs['href'],
  schemes: RichTextValues.linkSchemes,
  base: () => site, // only called for a relative url
);

// an image src: data:image/... allowed
final Uri? src = RichTextValues.url(
  attrs['src'],
  schemes: RichTextValues.imageSchemes,
  base: () => site,
  allowDataImage: true,
);

final double? width = RichTextValues.positiveNumber(attrs['width']);
final String? videoId = RichTextValues.youtubeVideoId(attrs['src']);
final Map<String, String> style = RichTextValues.imageStyle(attrs['containerStyle']);

// a textStyle color as 0xAARRGGBB: `Color(argb)` in Flutter
final int? argb = RichTextValues.color(attrs['color']);

final bool visible = hasVisibleContent(json);
final List<String> images = extractImageUrls(json);
```

`RichTextValues.color` parses hex, `rgb()` / `rgba()`, `hsl()` / `hsla()`, named colors and `transparent` (Dart only: the JS renderer passes the color to the browser).

## Development

```sh
npm test                  # builds, then runs test/*.test.js
cd dart && dart test      # runs dart/test against the same fixtures
```

After changing `data/allow-lists.json`, regenerate the Dart copy (a git dependency has no build step, so it is committed):

```sh
cd dart && dart run tool/generate_allow_lists.dart
```
