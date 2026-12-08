// Rendering checks (JS only: the Dart package has the value checks, not a renderer).
import assert from "node:assert/strict";
import { describe, test } from "node:test";

import { renderBlogContent } from "../dist/src/index.js";

const render = (...content) =>
  renderBlogContent(JSON.stringify({ type: "doc", content }));

const list = (attrs) => ({
  type: "orderedList",
  attrs,
  content: [
    {
      type: "listItem",
      content: [
        { type: "paragraph", content: [{ type: "text", text: "item" }] },
      ],
    },
  ],
});

describe("orderedList start", () => {
  test("renders start", () =>
    assert.match(render(list({ start: 3 })), /^<ol start="3"><li>/));

  test("renders 0 and negative starts", () => {
    assert.match(render(list({ start: 0 })), /^<ol start="0">/);
    assert.match(render(list({ start: -2 })), /^<ol start="-2">/);
  });

  test("leaves out the default start", () =>
    assert.match(render(list({ start: 1 })), /^<ol><li>/));

  test("leaves out a start that isn't an integer", () => {
    for (const start of [
      null,
      "3",
      2.5,
      "3\" onclick=\"x",
      Number.MAX_VALUE,
      true,
    ]) {
      assert.match(render(list({ start })), /^<ol><li>/, String(start));
    }
    assert.match(render(list(undefined)), /^<ol><li>/);
  });
});

describe("sanitizing", () => {
  test("a blocked link is plain text", () =>
    assert.equal(
      render({
        type: "paragraph",
        content: [
          {
            type: "text",
            text: "x",
            marks: [{ type: "link", attrs: { href: "javascript:alert(1)" } }],
          },
        ],
      }),
      "<p>x</p>",
    ));

  test("a resize image keeps only the allowed style", () =>
    assert.match(
      render({
        type: "imageResize",
        attrs: {
          src: "https://a.com/a.png",
          containerStyle: "width: 120px; cursor: pointer; width: 50%",
        },
      }),
      /<div style="width: 50%;">/,
    ));
});
