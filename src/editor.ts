/*
 * `tiptap-render-html/editor`: the tiptap extensions of the admin editor, so the editor and the renderers
 * (this package's, and the Flutter one through dart/) agree on the nodes and marks a document can hold.
 * fixtures/editor-document.json holds one of each, and the tests check that every renderer handles them.
 *
 * The tiptap packages are optional peer dependencies, imported by this entry only: the renderer entry
 * (`tiptap-render-html`) pulls none of them.
 *
 * Not here: the image upload extension (`imageUpload` node) and the Vue UI (toolbar, popovers), which stay
 * in the admin.
 */
import type { AnyExtension } from "@tiptap/core";
import Image from "@tiptap/extension-image";
import { TextAlign } from "@tiptap/extension-text-align";
import { Color, TextStyle } from "@tiptap/extension-text-style";
import Youtube from "@tiptap/extension-youtube";
import { StarterKit, type StarterKitOptions } from "@tiptap/starter-kit";
import ImageResize from "tiptap-extension-resize-image";

export interface EditorExtensionsOptions {
  /**
   * The StarterKit options (default `{}`), or false to leave StarterKit out, for a host that adds it
   * itself: Nuxt UI's `UEditor` always does (give it the options with its `starter-kit` prop).
   */
  starterKit?: Partial<StarterKitOptions> | false;
}

function starterKitExtensions(
  starterKit: EditorExtensionsOptions["starterKit"] = {},
): AnyExtension[] {
  return starterKit === false ? [] : [StarterKit.configure(starterKit)];
}

/**
 * The full editor (blogs, notices, faqs): the StarterKit nodes and marks, images (`image` when pasting
 * an <img>, `imageResize` when inserting one), text alignment, text color and YouTube videos.
 *
 * `image` is the plain tiptap image: `UEditor` adds it by default too, so give it `:image="false"`
 * with these extensions.
 */
export function editorExtensions(
  options: EditorExtensionsOptions = {},
): AnyExtension[] {
  return [
    ...starterKitExtensions(options.starterKit),
    Image,
    ImageResize,
    TextAlign.configure({ types: ["heading", "paragraph", "image"] }),
    Color.configure({ types: ["textStyle"] }),
    TextStyle,
    Youtube.configure({
      controls: false,
      nocookie: true,
      disableKBcontrols: true,
      interfaceLanguage: "ko",
    }),
  ];
}

/**
 * The compact editor (a short text inside a form): the StarterKit nodes and marks, and text color.
 * No image, video nor alignment.
 */
export function compactEditorExtensions(
  options: EditorExtensionsOptions = {},
): AnyExtension[] {
  return [
    ...starterKitExtensions(options.starterKit),
    Color.configure({ types: ["textStyle"] }),
    TextStyle,
  ];
}
