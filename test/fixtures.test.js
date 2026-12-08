// The cases of fixtures/*.json, shared with the Dart package (dart/test/fixtures_test.dart).
// Runs against the build (`npm test` builds first): what npm installs.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { describe, test } from "node:test";

import { extractImageUrls, hasVisibleContent } from "../dist/src/index.js";
import {
  IMAGE_SCHEMES,
  LINK_SCHEMES,
  getYoutubeVideoId,
  imageStyleDeclarations,
  sanitizeColor,
  sanitizeUrl,
  toPositiveNumber,
} from "../dist/src/values.js";

const fixture = (name) =>
  JSON.parse(
    readFileSync(new URL(`../fixtures/${name}.json`, import.meta.url), "utf8"),
  );

// a readable test name: JSON keeps "\t", "\u0001"... visible
const label = (c) => c.description ?? JSON.stringify(c.input);

describe("positive numbers", () => {
  for (const c of fixture("positive-numbers")) {
    test(label(c), () => assert.equal(toPositiveNumber(c.input), c.expected));
  }
});

describe("urls", () => {
  const { base, cases } = fixture("urls");

  // the JS check keeps a relative url as it is: resolve it like the browser does before comparing
  const check = (actual, expected) => {
    if (expected === null) return assert.equal(actual, null);
    assert.notEqual(actual, null);
    assert.equal(new URL(actual, base).href, new URL(expected).href);
  };

  for (const c of cases) {
    test(label(c), () => {
      check(sanitizeUrl(c.input, LINK_SCHEMES), c.link);
      check(
        sanitizeUrl(c.input, IMAGE_SCHEMES, { allowDataImage: true }),
        c.image,
      );
    });
  }
});

describe("youtube video ids", () => {
  for (const c of fixture("youtube")) {
    test(label(c), () => assert.equal(getYoutubeVideoId(c.input), c.expected));
  }
});

describe("image styles", () => {
  for (const c of fixture("image-styles")) {
    test(label(c), () =>
      assert.deepEqual(
        Object.fromEntries(imageStyleDeclarations(c.input)),
        c.expected,
      ),
    );
  }
});

// parsed by Dart only: a color the app shows must be one the web keeps too
describe("colors", () => {
  for (const c of fixture("colors").cases) {
    if (c.expected === null) continue;
    test(label(c), () => assert.notEqual(sanitizeColor(c.input), null));
  }
});

describe("hasVisibleContent", () => {
  for (const c of fixture("visible-content")) {
    test(label(c), () => assert.equal(hasVisibleContent(c.input), c.expected));
  }
});

describe("extractImageUrls", () => {
  for (const c of fixture("image-urls")) {
    test(label(c), () =>
      assert.deepEqual(extractImageUrls(c.input), c.expected),
    );
  }
});
