// The editor extensions (tiptap-render-html/editor) against the renderer: fixtures/editor-document.json
// holds one of each of their nodes and marks, and the renderer must handle every one.
// The Dart side runs the same document in dart/test/editor_document_test.dart.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { describe, test } from "node:test";

import { getSchema } from "@tiptap/core";

import {
  compactEditorExtensions,
  editorExtensions,
} from "../dist/src/editor.js";
import {
  RENDERED_MARK_TYPES,
  RENDERED_NODE_TYPES,
  extractImageUrls,
  hasVisibleContent,
  renderBlogContent,
} from "../dist/src/index.js";

const readJson = (path) =>
  JSON.parse(readFileSync(new URL(path, import.meta.url), "utf8"));

const fixture = readJson("../fixtures/editor-document.json");
const contentTypes = readJson("../data/content-types.json");

const schema = getSchema(editorExtensions());
const compactSchema = getSchema(compactEditorExtensions());

/** The node and mark types used in a document */
function typesOf(document) {
  const nodes = new Set();
  const marks = new Set();
  const visit = (node) => {
    nodes.add(node.type);
    for (const mark of node.marks ?? []) marks.add(mark.type);
    for (const child of node.content ?? []) visit(child);
  };
  visit(document);
  return { nodes, marks };
}

const sorted = (values) => [...values].sort();
const used = typesOf(fixture.document);

describe("the editor document fixture", () => {
  test("is a document of the editor, with every attribute", () => {
    const node = schema.nodeFromJSON(fixture.document);
    node.check();
    // prosemirror's attrs have no prototype: compare as JSON
    assert.deepEqual(JSON.parse(JSON.stringify(node.toJSON())), fixture.document);
  });

  test("has every node type of the editor", () =>
    assert.deepEqual(sorted(used.nodes), sorted(Object.keys(schema.nodes))));

  test("has every mark type of the editor", () =>
    assert.deepEqual(sorted(used.marks), sorted(Object.keys(schema.marks))));

  test("the compact editor has no type the full one hasn't", () => {
    for (const type of Object.keys(compactSchema.nodes))
      assert.ok(used.nodes.has(type), type);
    for (const type of Object.keys(compactSchema.marks))
      assert.ok(used.marks.has(type), type);
  });
});

describe("the renderer", () => {
  test("handles every node type of the editor", () => {
    const missing = [...used.nodes].filter(
      (type) => !RENDERED_NODE_TYPES.includes(type),
    );
    assert.deepEqual(missing, [], `node types not rendered: ${missing}`);
  });

  test("handles every mark type of the editor", () => {
    const missing = [...used.marks].filter(
      (type) => !RENDERED_MARK_TYPES.includes(type),
    );
    assert.deepEqual(missing, [], `mark types not rendered: ${missing}`);
  });

  // the list the Dart package gives to a Flutter renderer
  test("handles the types of data/content-types.json, no more, no less", () => {
    assert.deepEqual(sorted(RENDERED_NODE_TYPES), sorted(contentTypes.nodeTypes));
    assert.deepEqual(sorted(RENDERED_MARK_TYPES), sorted(contentTypes.markTypes));
  });

  test("renders the document", () => {
    const html = renderBlogContent(JSON.stringify(fixture.document));
    for (const part of [
      '<h2 style="text-align: center">Heading</h2>',
      "<strong>bold </strong>",
      "<em>italic </em>",
      "<u>underline </u>",
      "<s>strike </s>",
      "<code>code</code><br>",
      '<span style="color: #f2545b">red </span>',
      '<a href="https://example.com/blog/12" target="_blank" rel="noopener noreferrer">link </a>',
      '<a href="mailto:a@example.com" target="_blank" rel="noopener noreferrer" style="color: #00a0f6"><strong style="color: #00a0f6"><em><u><s>every mark but code</s></u></em></strong></a>',
      '<blockquote><p style="text-align: justify">quote</p></blockquote>',
      "<ul><li><p>bullet</p></li></ul>",
      '<ol start="3"><li><p>third</p></li></ol>',
      "<pre><code>const a = 1 &lt; 2;</code></pre>",
      "<hr>",
      '<div style="text-align: center">',
      '<img src="https://example.com/pasted.png" alt="pasted"',
      '<div style="display: flex; margin: 0;">',
      '<div style="width: 300px; height: auto; margin: 0 auto;">',
      '<img src="https://example.com/inserted.png" alt="">',
      'src="https://www.youtube.com/embed/dQw4w9WgXcQ?start=12"',
      "<p><br></p>",
    ]) {
      assert.ok(html.includes(part), part);
    }
  });

  test("finds the images and the visible content", () => {
    assert.deepEqual(extractImageUrls(fixture.document), fixture.imageUrls);
    assert.equal(hasVisibleContent(fixture.document), true);
  });
});

// the tiptap packages are optional peer dependencies, for the editor entry only
test("the renderer entry imports no tiptap package", () => {
  for (const file of ["index.js", "values.js"]) {
    const source = readFileSync(
      new URL(`../dist/src/${file}`, import.meta.url),
      "utf8",
    );
    const imports = [...source.matchAll(/(?:from|import)\s*["']([^"']+)["']/g)]
      .map(([, specifier]) => specifier)
      .filter((specifier) => !specifier.startsWith("."));
    assert.deepEqual(imports, file === "index.js" ? ["isomorphic-dompurify"] : [], file);
  }
});
