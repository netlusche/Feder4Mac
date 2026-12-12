# Feder4Mac Roadmap

This is the plan for the next versions of Feder4Mac: what each release contains, how it will work on the Mac and what still needs deciding. It is a plan, not a promise. Details change as the work shows what fits, and this file changes with them.

Feder4Mac follows the [roadmap of Feder for Linux](https://github.com/netlusche/Feder/blob/main/ROADMAP.md) and uses the same version numbers, so that both apps stay in step (since 1.3.0, Feder4Mac 1.x has the features of Feder 1.x). Where macOS already does something itself, Feder4Mac uses that instead of rebuilding it, and this roadmap says so.

Suggestions are welcome as an [issue](https://github.com/netlusche/Feder4Mac/issues).

**Status:** 📝 Planned · 🚧 In progress · ✅ Done · 🍎 Done by macOS · ➖ Not needed on the Mac

## Overview

| Version | Theme | Status | Main points on the Mac |
|---|---|---|---|
| [1.4.0](#140--formatted-editor) | Formatted editor | 📝 Planned | Larger headings (the rest of the formatting is already there), hidden markup in focus and Hemingway mode, first unit tests |
| [1.5.0](#150--overview-and-safety) | Overview and safety | 📝 Planned | Outline; drafts, cursor position per file and clearing Open Recent are already there |
| [1.6.0](#160--language-and-export) | Language and export | 📝 Planned | Spell checking, custom templates for Word and ODT |
| [Later](#later) | Ideas | 💭 | Project or book mode |

The order follows Feder. The inline Markdown parser from 1.4.0 is also the base for leaving code and links out of the spell checker (1.6.0).

---

## 1.4.0 – Formatted editor

**Goal:** the editor shows Markdown formatting directly: bold looks bold, headings are larger, and the Markdown characters fade into the background. In focus and Hemingway mode they disappear completely, except on the line you are writing.

### ➖ Phase 1 of Feder: modules

On Linux, `feder.py` (about 2,000 lines) is split into a package. Feder4Mac is already split into small Swift files by area (`Editor/`, `Preview/`, `Export/`, `Settings/`), so there is nothing to do. What Feder4Mac takes over from this phase is the **unit tests** (see Tests below).

### Stage 1: Formatted markup (all modes)

**Already there** (`MarkdownHighlighter`): Markdown characters are faded; bold, italic and strikethrough are formatted; inline code has a subtle background; links show their text in the accent color with `[`, `](url)` faded; headings are bold; code blocks and quotes have their own colors. Colors are dynamic system colors, so light and dark mode follow automatically.

**Still to do:**

- Headings H1 to H3 larger (scale 1.6, 1.35, 1.15, as on Linux), H4 to H6 bold only.
- Switching the regular expressions to the shared parser (see Technical design), so that edge cases such as `***bold italic***`, nesting and `snake_case_word` match Feder exactly and stage 2 knows every marker.

### Stage 2: Hidden markup (focus and Hemingway mode only)

Same behavior as on Linux:

- The faded characters become invisible.
- **The line with the cursor always shows its Markdown**, faded as in stage 1, and hides it again when the cursor leaves. With a selection, every selected line shows its Markdown.
- Outside the cursor line, links show only their text.
- The focus dimming (current sentence bright, the rest dimmed) keeps working and keeps the highest priority. Typewriter scrolling stays correct.
- Hemingway mode keeps blocking deletion. Invisible characters can never be deleted or changed, and the formatting buttons keep working.

#### Left as they are

Always visible, no special formatting: list markers, quote `>`, tables, fenced code blocks including Mermaid, footnotes, HTML, images, front matter. Inside code no other markup is recognized. Escapes like `\*` are not markup.

#### Settings

A new group **Editor** in Settings (⌘,), both switches taking effect at once:

| Setting | Defaults key | Default |
|---|---|---|
| Show formatting in the editor | `inlineFormat` | on |
| Hide Markdown characters in focus and Hemingway mode | `hideMarkup` | on, only available when the first switch is on |

#### Technical design (macOS)

- **Parser without AppKit**, `Editor/InlineMarkup.swift`: `spans(in: String) -> [(range: NSRange, kind)]` with kinds like `marker`, `bold`, `italic`, `strike`, `code`, `h1` … `h6`, `linkText`, `linkURL`. Ranges are UTF-16 based, so they fit `NSTextStorage` (umlauts and emoji). Same rules as Feder's parser: simplified CommonMark delimiter runs, so `***bold italic***`, `**bold _italic_**` and `snake_case_word` come out right; unfinished markup is not formatted.
- **Stage 1** builds on `MarkdownHighlighter`, which already restyles only the touched paragraph after an edit and the whole document only when code fences change.
- **Stage 2** marks hidden characters with a custom attribute and hides them in `NSLayoutManagerDelegate.layoutManager(_:shouldGenerateGlyphs:…)` by giving their glyphs the `.null` property. When the cursor moves, only the glyphs of the old and the new cursor line are invalidated. The focus dimming stays a temporary attribute of the layout manager, so it keeps the highest priority.
- **Checkpoint for invisible text:** before building stage 2 out, a small prototype checks how `NSTextView` behaves with null glyphs: arrow keys, ⌘← and ⌘→, mouse click, double-click to select a word, wrapping, and cursor positions set by code (cursor restore since 1.3.0, find, outline in 1.5.0). If the cursor can end up inside hidden text, the problem and a proposed solution come first.
- **Performance:** smooth typing with the 40,000-word test document.

#### Tests

- A first **unit test target** (XCTest, no UI) for the parser, at least: bold, italic with `*` and `_`, `***`, nesting, strikethrough; inline code containing `**`; headings H1 to H6 and `#` without a space; links, images, escapes; code blocks including Mermaid; unfinished markup; umlauts and emoji; `snake_case_word`.
- Also covered: word count (`TextStatistics`), Mermaid block detection and the pandoc `{.mermaid}` syntax.
- Manual checklist: normal, focus and Hemingway mode, light and dark, both switches, cursor navigation, selection, formatting buttons, undo, find, a large document, exports unchanged.

---

## 1.5.0 – Overview and safety

**Goal:** finding your way in long documents, and losing nothing.

### 📝 Outline

- A button in the toolbar opens a **popover with all headings**, indented by level, as on Linux.
- A click moves the cursor to the heading and centres it (as the cursor restore of 1.3.0 does); the preview follows through the existing scroll sync.
- The heading at the cursor is highlighted.
- Headings come from cmark, which the preview already uses, so headings inside code blocks are ignored and the source line is known.
- **Open:** keyboard shortcut (⇧⌘O is already the task list); whether Setext headings (`===`, `---`) are included, which cmark would give for free.

### 🍎 Drafts for new documents

macOS already keeps documents that were never saved: they are saved automatically in the background and come back after a restart or a crash. Feder4Mac uses this as it is.

### ✅ Cursor position per file

Done in Feder4Mac 1.3.0: the last 50 files reopen where you left them.

### 🍎 Clear list for Open Recent

macOS already offers **File → Open Recent → Clear Menu**.

---

## 1.6.0 – Language and export

**Goal:** Feder4Mac points out typos, and Word and ODT exports can use your own layout.

### 📝 Spell checking

- macOS has spell checking built in (`NSTextView`, the system dictionaries, **Edit → Spelling and Grammar**). Feder4Mac currently switches it off; it will be switched on and refined. No new dependency.
- Misspelled words are underlined, the context menu offers suggestions.
- **Not checked:** code blocks, inline code, URLs and Markdown characters, using the regions of the 1.4.0 parser (results in those ranges are filtered out).
- Settings: spell checking on or off (default on). The language follows the system's automatic detection; Edit → Spelling and Grammar → Show Spelling and Grammar picks another one.
- Hemingway mode: replacing a word with a suggestion would delete text, so it stays blocked, like typing over a selection.
- Automatic correction stays off, as now, so nothing changes without asking.
- **Open:** whether the language can be set per document.

### 📝 Custom templates for Word and ODT

- Settings get an **Export** group with one template file each for Word (`.docx`) and ODT (`.odt`), with a button to go back to the default.
- Feder4Mac passes the template to pandoc as `--reference-doc`, as Feder does.
- If the template file is missing, Feder4Mac exports without it and says so.
- The READMEs explain how to start a template: `pandoc -o template.docx --print-default-data-file reference.docx`
- **Open:** a button that creates such a starting template directly.

---

## Later

Ideas without a version yet:

- **Project or book mode:** several Markdown files as chapters of one work, with an order, an overview across all chapters and a combined export. Builds on the parser (1.4.0) and the outline (1.5.0).

---

## How a release is made

1. A branch per release, for example `release/v1.5.0`; documentation-only changes on `docs/…`.
2. Small commits with clear messages.
3. Before the release: `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` in the Xcode project, German strings in `Localizable.xcstrings`, READMEs (EN/DE) and screenshots, `CHANGELOG.md` with version and date.
4. Testing in the real app, including the 40,000-word test document, light and dark mode and every export.
5. Pull request to `main`, then the tag `vX.Y.Z` on the merge commit.
6. Release DMG with `tools/build-release.sh` from the merged `main`.
7. GitHub release “Feder4Mac X.Y.Z” with the changes, the update note (Gatekeeper asks again after every update), the README links and the DMG's SHA-256.
8. This roadmap gets its status updated.
