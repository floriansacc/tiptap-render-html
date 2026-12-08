/*
 * The checks of the values read from tiptap `attrs`. The allow-lists come from data/allow-lists.json,
 * shared with the Dart package (dart/), and the cases of fixtures/*.json run against both.
 */
import allowLists from "../data/allow-lists.json" with { type: "json" };

export const LINK_SCHEMES: readonly string[] = allowLists.linkSchemes;
export const IMAGE_SCHEMES: readonly string[] = allowLists.imageSchemes;

// a plain decimal number: no hex (`0x10`), binary, `Infinity`... that `Number()` would also read
const DECIMAL = /^[+-]?(\d+\.?\d*|\.\d+)(e[+-]?\d+)?$/i;

/** A positive number, or null (also for "", null, true, "100px", "1\" onload=..."...) */
export function toPositiveNumber(value: unknown): number | null {
  let n: number;
  if (typeof value === "number") n = value;
  else if (typeof value === "string" && DECIMAL.test(value.trim()))
    n = Number(value.trim());
  else return null;

  return Number.isFinite(n) && n > 0 ? n : null;
}

// hex, rgb(a), hsl(a) or a named color. No other css function (url(), var()...) and no `;` to add a property
const CSS_COLOR =
  /^(#[0-9a-f]{3,8}|rgba?\([\d.%\s,/]+\)|hsla?\([\d.%\s,/deg]+\)|[a-z]+)$/i;

export function sanitizeColor(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const color = value.trim();
  return CSS_COLOR.test(color) ? color : null;
}

/**
 * The url if its scheme is allowed (or if it's relative), null otherwise (`javascript:`, `vbscript:`, `data:`...).
 * Browsers ignore whitespace and control characters inside a scheme (`java\tscript:` runs), so the
 * scheme is read without them.
 */
export function sanitizeUrl(
  value: unknown,
  schemes: readonly string[],
  { allowDataImage = false } = {},
): string | null {
  if (typeof value !== "string") return null;
  const url = value.trim();
  const compact = url.replace(/[\u0000- \u007f]/g, "");
  if (!compact) return null;

  // pasted images can be inlined as base64, a data image can't run script inside an <img>
  if (allowDataImage && /^data:image\//i.test(compact)) return url;

  const scheme = compact.match(/^([a-z][a-z\d+.-]*):/i)?.[1];
  if (scheme === undefined) return url; // relative url: /path, #anchor, ?query, //host
  return schemes.includes(scheme.toLowerCase()) ? url : null;
}

const YOUTUBE_HOSTS: readonly string[] = allowLists.youtubeHosts;

/** The video id of a youtube url (watch, youtu.be, embed, shorts, live), null if it's not one */
export function getYoutubeVideoId(src: unknown): string | null {
  if (typeof src !== "string") return null;

  let url: URL;
  try {
    url = new URL(src.trim());
  } catch {
    return null;
  }
  if (url.protocol !== "https:" && url.protocol !== "http:") return null;

  const host = url.hostname.toLowerCase();
  if (!YOUTUBE_HOSTS.includes(host)) return null;

  let id: string | null;
  if (host === "youtu.be") id = url.pathname.slice(1);
  else if (url.pathname === "/watch") id = url.searchParams.get("v");
  else
    id = url.pathname.match(/^\/(?:embed|shorts|live)\/([^/]+)/)?.[1] ?? null;

  return id && /^[\w-]{1,64}$/.test(id) ? id : null;
}

const CSS_DIMENSION = /^(-?\d+(\.\d+)?(px|em|rem|%|vw|vh)|0|auto)$/i;
const isDimensions = (value: string) =>
  value.split(/\s+/).every((token) => CSS_DIMENSION.test(token));
const isOneOf = (allowed: readonly string[]) => (value: string) =>
  allowed.includes(value.toLowerCase());
const never = () => false;

// the properties tiptap-extension-resize-image writes in `wrapperStyle` / `containerStyle`
// (its editor only properties, like `cursor`, are dropped): "dimensions", or the allowed keywords.
// A Map, not an object: `constructor` or `__proto__` would find a function on an object's prototype
const IMAGE_STYLE_PROPERTIES = new Map<string, (value: string) => boolean>(
  Object.entries(
    allowLists.imageStyleProperties as Record<string, string | string[]>,
  ).map(([property, rule]) => [
    property,
    rule === "dimensions"
      ? isDimensions
      : Array.isArray(rule)
        ? isOneOf(rule)
        : never,
  ]),
);

/** The allowed declarations of a style string, property → value (the last one wins, like in css) */
export function imageStyleDeclarations(value: unknown): Map<string, string> {
  const declarations = new Map<string, string>();
  if (typeof value !== "string") return declarations;

  for (const declaration of value.split(";")) {
    const colon = declaration.indexOf(":");
    if (colon === -1) continue;

    const property = declaration.slice(0, colon).trim().toLowerCase();
    const propertyValue = declaration.slice(colon + 1).trim();
    const isValid = IMAGE_STYLE_PROPERTIES.get(property);
    if (isValid && propertyValue && isValid(propertyValue))
      declarations.set(property, propertyValue);
  }
  return declarations;
}

/** Rebuilds a style string with only the allowed properties, and values matching their check */
export function sanitizeImageStyle(value: unknown): string {
  return [...imageStyleDeclarations(value)]
    .map(([property, propertyValue]) => `${property}: ${propertyValue};`)
    .join(" ");
}
