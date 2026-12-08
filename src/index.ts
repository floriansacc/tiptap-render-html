// isomorphic: plain dompurify needs a DOM, and the html is also rendered on the server (Nuxt SSR)
import DOMPurify from "isomorphic-dompurify";
import {
  IMAGE_SCHEMES,
  LINK_SCHEMES,
  getYoutubeVideoId,
  sanitizeColor,
  sanitizeImageStyle,
  sanitizeUrl,
  toPositiveNumber,
} from "./values.js";
import contentTypes from "../data/content-types.json" with { type: "json" };

/*
 * Renders the tiptap JSON of a blog / notice / faq to HTML, shown with `v-html`.
 *
 * The JSON comes from the database: it can hold anything, not only what the editor produces.
 * So nothing from `attrs` is trusted:
 * - every value is escaped, and checked against what the editor can produce (allowlists, numbers, url schemes: src/values.ts)
 * - the final HTML goes through DOMPurify as a second layer, in case the renderer misses something
 */

function escapeHtml(str: string): string {
  return str
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#039;");
}

// --- value checks ---------------------------------------------------------

const TEXT_ALIGNS = ["left", "center", "right", "justify"];

function getAlignStyle(node: any): string {
  const align = node.attrs?.textAlign;
  return TEXT_ALIGNS.includes(align) && align !== "left"
    ? ` style="text-align: ${align}"`
    : "";
}

// exactly what the youtube case renders, checked again by DOMPurify on every iframe
const YOUTUBE_EMBED_URL =
  /^https:\/\/www\.youtube\.com\/embed\/[\w-]{1,64}(\?start=\d+)?$/;

// --- rendering ------------------------------------------------------------

// the marks that only wrap the text, inner → outer; `textStyle` (its color) and `link` come around them all
const WRAPPING_MARKS: [type: string, wrap: (html: string, colorStyle: string) => string][] = [
  ["code", (html, colorStyle) => `<code${colorStyle}>${html}</code>`],
  ["strike", (html) => `<s>${html}</s>`],
  ["underline", (html) => `<u>${html}</u>`],
  ["italic", (html) => `<em>${html}</em>`],
  ["bold", (html, colorStyle) => `<strong${colorStyle}>${html}</strong>`],
];

/**
 * Renders a text node with its marks, nested in a fixed order (outer → inner):
 * link > textStyle span > bold > italic > underline > strike > code.
 *
 * The page shows the html inside `prose` (tailwind typography), which gives `strong`, `code` and `a`
 * their own color: an inherited color from an outer span is overridden there. So the textStyle color
 * is repeated on those elements, and em/u/s (decoration color included) inherit it from them.
 */
function renderText(node: any): string {
  const raw = typeof node.text === "string" ? node.text : "";
  // an empty text would still produce empty tags, and keep its paragraph from getting a <br>
  if (!raw) return "";

  const marks: any[] = Array.isArray(node.marks) ? node.marks : [];
  const hasMark = (type: string) => marks.some((m) => m?.type === type);

  const textStyle = marks.find((m) => m?.type === "textStyle")?.attrs ?? {};
  const color = sanitizeColor(textStyle.color);
  const colorStyle = color ? ` style="color: ${escapeHtml(color)}"` : "";

  let html = escapeHtml(raw);
  for (const [type, wrap] of WRAPPING_MARKS) {
    if (hasMark(type)) html = wrap(html, colorStyle);
  }

  const linkMark = marks.find((m) => m?.type === "link");
  // a link with a blocked url (javascript:...) is rendered as plain text
  const href = linkMark
    ? sanitizeUrl(linkMark.attrs?.href, LINK_SCHEMES)
    : null;
  if (href) {
    const target = linkMark.attrs?.target === "_self" ? "_self" : "_blank";
    html = `<a href="${escapeHtml(href)}" target="${target}" rel="noopener noreferrer"${colorStyle}>${html}</a>`;
  } else if (color) {
    html = `<span${colorStyle}>${html}</span>`;
  }

  return html;
}

function renderImage(node: any): string {
  const src = sanitizeUrl(node.attrs?.src, IMAGE_SCHEMES, {
    allowDataImage: true,
  });
  if (!src) return "";

  const { alt, title } = node.attrs;
  const width = toPositiveNumber(node.attrs.width);
  const height = toPositiveNumber(node.attrs.height);
  const sizeAttrs = `${width ? ` width="${width}"` : ""}${height ? ` height="${height}"` : ""}`;
  const titleAttr =
    typeof title === "string" && title ? ` title="${escapeHtml(title)}"` : "";

  return `
        <div${getAlignStyle(node)}>
          <img src="${escapeHtml(src)}" alt="${escapeHtml(String(alt ?? ""))}"${titleAttr}${sizeAttrs} style="display: inline-block; max-width: 100%; height: auto;" />
        </div>`;
}

function renderImageResize(node: any): string {
  const src = sanitizeUrl(node.attrs?.src, IMAGE_SCHEMES, {
    allowDataImage: true,
  });
  if (!src) return "";

  const width = toPositiveNumber(node.attrs.width);
  return `
        <div style="${escapeHtml(sanitizeImageStyle(node.attrs.wrapperStyle))}">
          <div style="${escapeHtml(sanitizeImageStyle(node.attrs.containerStyle))}">
            <img src="${escapeHtml(src)}" alt="${escapeHtml(String(node.attrs.alt ?? ""))}"${width ? ` width="${width}"` : ""} />
          </div>
        </div>`;
}

function renderYoutube(node: any): string {
  // the embed url is rebuilt from the video id, never taken from `src`
  const videoId = getYoutubeVideoId(node.attrs?.src);
  if (!videoId) return "";

  const start = toPositiveNumber(node.attrs?.start);
  const embedUrl = `https://www.youtube.com/embed/${videoId}${start ? `?start=${Math.floor(start)}` : ""}`;
  const width = toPositiveNumber(node.attrs?.width) ?? 640;
  const height = toPositiveNumber(node.attrs?.height) ?? 480;

  return `
        <div style="display: flex; justify-content: center; margin: 1rem 0;">
          <iframe
            src="${embedUrl}"
            width="${width}"
            height="${height}"
            frameborder="0"
            allowfullscreen
            allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture"
          ></iframe>
        </div>`;
}

// a Map, not an object: a `type` like "constructor" would find a function on an object's prototype
const NODE_RENDERERS = new Map<string, (node: any) => string>([
  ["doc", (node) => renderChildren(node)],
  [
    "paragraph",
    (node) => `<p${getAlignStyle(node)}>${renderChildren(node) || "<br>"}</p>`,
  ],
  [
    "heading",
    (node) => {
      const level = Number(node.attrs?.level);
      // the level goes in the tag name: anything else than 1-6 falls back to a paragraph
      const tag =
        Number.isInteger(level) && level >= 1 && level <= 6 ? `h${level}` : "p";
      return `<${tag}${getAlignStyle(node)}>${renderChildren(node) || "<br>"}</${tag}>`;
    },
  ],
  ["text", renderText],
  ["youtube", renderYoutube],
  // plain tiptap image, created when pasting content with <img> (ex: external page, badges)
  ["image", renderImage],
  ["imageResize", renderImageResize],
  ["bulletList", (node) => `<ul>${renderChildren(node)}</ul>`],
  [
    "orderedList",
    (node) => {
      // tiptap stores the first number as `start` (1 by default), the html default too
      const start = node.attrs?.start;
      const startAttr =
        Number.isSafeInteger(start) && start !== 1 ? ` start="${start}"` : "";
      return `<ol${startAttr}>${renderChildren(node)}</ol>`;
    },
  ],
  ["listItem", (node) => `<li>${renderChildren(node)}</li>`],
  ["blockquote", (node) => `<blockquote>${renderChildren(node)}</blockquote>`],
  // the text nodes already escape
  ["codeBlock", (node) => `<pre><code>${renderChildren(node)}</code></pre>`],
  ["hardBreak", () => `<br>`],
  ["horizontalRule", () => `<hr>`],
  // the placeholder of an image still uploading in the admin editor: nothing to show yet
  ["imageUpload", () => ""],
]);

/** The node types the renderer handles (any other renders its children only), as listed in data/content-types.json */
export const RENDERED_NODE_TYPES: readonly string[] = [...NODE_RENDERERS.keys()];

/** The mark types the renderer handles (any other is ignored), as listed in data/content-types.json */
export const RENDERED_MARK_TYPES: readonly string[] = [
  ...WRAPPING_MARKS.map(([type]) => type),
  "textStyle",
  "link",
];

function renderNode(node: any): string {
  if (!node || typeof node !== "object") return "";

  const render =
    typeof node.type === "string" ? NODE_RENDERERS.get(node.type) : undefined;
  return render ? render(node) : renderChildren(node);
}

function renderChildren(node: any): string {
  return Array.isArray(node.content)
    ? node.content.map(renderNode).join("")
    : "";
}

// --- sanitizing -----------------------------------------------------------

/**
 * Second layer: removes anything executable (event handlers, scripts, javascript: urls...) the renderer let through.
 *
 * Iframes are allowed for youtube only: any other src is dropped. The hook is added for this call only:
 * - in the browser, the DOMPurify instance is shared with the app, which shouldn't get our iframe rule
 * - on the server, `clearWindow()` replaces the instance, which would silently lose a hook added once at import
 * `sanitize` is synchronous, so no other call can run between add and remove.
 */
function sanitizeHtml(html: string): string {
  DOMPurify.addHook("uponSanitizeAttribute", (node, data) => {
    if (
      node.nodeName === "IFRAME" &&
      data.attrName === "src" &&
      !YOUTUBE_EMBED_URL.test(data.attrValue)
    ) {
      data.keepAttr = false;
    }
  });

  try {
    return DOMPurify.sanitize(html, {
      ADD_TAGS: ["iframe"],
      ADD_ATTR: ["target", "allow", "allowfullscreen", "frameborder"],
    });
  } finally {
    DOMPurify.removeHook("uponSanitizeAttribute");
  }
}

export function renderBlogContent(json: string): string {
  return sanitizeHtml(renderNode(JSON.parse(json)));
}

// the JSON can hold anything: a node is an object, not null, a string or an array
function isNode(node: unknown): node is Record<string, any> {
  return typeof node === "object" && node !== null && !Array.isArray(node);
}

/** The `src` of every image (`image`, `imageResize`), as stored: not checked like when rendered */
export function extractImageUrls(node: any): string[] {
  if (!isNode(node)) return [];

  const urls: string[] = [];
  const src = node.attrs?.src;
  if (
    (node.type === "image" || node.type === "imageResize") &&
    typeof src === "string" &&
    src
  )
    urls.push(src);
  if (Array.isArray(node.content)) {
    for (const child of node.content) urls.push(...extractImageUrls(child));
  }
  return urls;
}

// nodes that are empty when they have no children: containers, line break, and the pending upload placeholder
const EMPTY_NODE_TYPES: readonly string[] = contentTypes.emptyNodeTypes;

/**
 * True if the editor JSON has visible content (non blank text, image, youtube, horizontal rule...).
 * `attrs` can't be used as a signal: TextAlign adds `{ textAlign: null }` to every paragraph, even empty ones.
 */
export function hasVisibleContent(node: any): boolean {
  if (!isNode(node)) return false;
  if (node.type === "text")
    return typeof node.text === "string" && node.text.trim().length > 0;
  if (Array.isArray(node.content) && node.content.length)
    return node.content.some(hasVisibleContent);

  return !EMPTY_NODE_TYPES.includes(node.type);
}
