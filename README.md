# tiptap-render-html

Render Tiptap JSON content to HTML, and check its values the same way from Dart / Flutter.

- the JS package (repository root): renders the Tiptap JSON to sanitized HTML (`tiptap-render-html`), and gives the Tiptap extensions of the editor that writes it (`tiptap-render-html/editor`)
- the Dart package ([`dart/`](dart)): the same value checks, for a Flutter renderer of the same JSON. Pure Dart, no Flutter dependency

Both read their allow-lists (link and image schemes, YouTube hosts, image style properties) from [`data/allow-lists.json`](data/allow-lists.json) and the node and mark types a renderer handles from [`data/content-types.json`](data/content-types.json), and run the same test cases from [`fixtures/`](fixtures). [`fixtures/editor-document.json`](fixtures/editor-document.json) holds one of every node and mark of the editor extensions: the tests fail when a renderer doesn't handle one.

## JS

### Install

```sh
npm install floriansacc/tiptap-render-html#1.4.0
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

#### `RENDERED_NODE_TYPES`, `RENDERED_MARK_TYPES`

The node and mark types the renderer handles. Any other node renders its children only, any other mark is ignored.

### Editor extensions

`tiptap-render-html/editor` gives the Tiptap extensions of the editor, so the editor only writes what the renderers handle. Its Tiptap packages are optional peer dependencies: install them to use it (the renderer entry needs none of them).

```sh
npm install @tiptap/core @tiptap/pm @tiptap/starter-kit @tiptap/extension-image @tiptap/extension-text-align @tiptap/extension-text-style @tiptap/extension-youtube tiptap-extension-resize-image
```

- `editorExtensions(options?)`: the full editor. StarterKit, `Image` (a pasted `<img>`), `tiptap-extension-resize-image` (an inserted image), `TextAlign` on heading / paragraph / image, `TextStyle` and `Color`, and `Youtube` (privacy-enhanced mode, no controls, no keyboard controls, Korean interface)
- `compactEditorExtensions(options?)`: the compact editor (a short text in a form). StarterKit, `TextStyle` and `Color`

`options.starterKit` gives the StarterKit options (default `{}`), or `false` to leave StarterKit out, for a host that adds it itself. The image upload and the editor UI aren't included.

With Nuxt UI's `UEditor`, which adds StarterKit itself, as well as `Image` and `Mention` by default:

```vue
<UEditor
  :extensions="
    compact
      ? compactEditorExtensions({ starterKit: false })
      : [imageUploadExtension, ...editorExtensions({ starterKit: false })]
  "
  :starter-kit="{}"
  :image="false"
  :mention="false"
  content-type="json"
/>
```

## Dart / Flutter

### Install

The package is in the `dart/` folder of this repository. In `pubspec.yaml`:

```yaml
dependencies:
  tiptap_render_html:
    git:
      url: https://github.com/floriansacc/tiptap-render-html.git
      path: dart
      ref: 1.4.0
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

// the node and mark types to handle, the same as the JS renderer
final List<String> nodeTypes = RichTextSchema.nodeTypes;
final List<String> markTypes = RichTextSchema.markTypes;
```

A test of the Flutter renderer can go through `RichTextSchema.nodeTypes`: when the editor gets a new node type, it is added to `data/content-types.json` (the JS tests require it), and the Flutter test fails until the app handles it.

`RichTextValues.color` parses hex, `rgb()` / `rgba()`, `hsl()` / `hsla()`, named colors and `transparent` (Dart only: the JS renderer passes the color to the browser).

### Korean line breaking (`keep-all`)

Flutter has no CSS `word-break: keep-all`: it breaks a line between any two Korean syllables. `keepAll` puts an invisible word joiner (U+2060, `wordJoiner`) between the letters a line could break between (at least one of them Korean, Chinese or Japanese), so lines only break at spaces and punctuation:

```dart
Text(keepAll('안녕하세요 반갑습니다'));

// the texts of one paragraph's spans, in order: also joins a word split
// between two spans, like `**굵게**입니다`
final List<String> runs = keepAllRuns(['굵게', '입니다']);
```

Call it once when building the spans, not on every build. A word longer than the line is still cut where it overflows, and selected text is copied with the joiners.

## Development

```sh
npm test                  # builds, then runs test/*.test.js
cd dart && dart test      # runs dart/test against the same fixtures
```

After changing `data/*.json`, regenerate the Dart copy (a git dependency has no build step, so it is committed):

```sh
cd dart && dart run tool/generate_data.dart
```

After changing the editor extensions (`src/editor.ts`) or upgrading Tiptap, the JS tests check `fixtures/editor-document.json` against their schema: add any new node, mark or attribute there, then handle it in the renderer and list it in `data/content-types.json`.
