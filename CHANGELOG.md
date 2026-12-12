# Changelog

All notable changes to Feder4Mac are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses [Semantic Versioning](https://semver.org/).

## [1.3.0] – 2026-12-12

Feder4Mac now has the features of Feder 1.3.0 for Linux, hence the jump from 1.1.0.

### Added
- **Settings** (⌘,) with the writing goal, and notes on automatic saving and on choosing the language, which macOS handles itself.
- **Writing goal** (off by default): a word goal, 1,000 unless you set another, shown as “420 / 1,000 words” with a slim progress bar next to the statistics: muted red, yellow from 50 %, green when the goal is reached. It counts the whole document or only the words written in this session. A short note appears once when the goal is reached.
- **Cursor position:** reopened documents put the cursor back where it was (for the last 50 files). macOS already reopens the windows of the last session.
- **Diagram button** in the insert group and **⇧⌘M** in the Format menu: inserts an example flowchart in the interface language or turns the selection into a diagram block.
- pandoc's ```` ```{.mermaid} ```` syntax is drawn as a diagram too.
- Mermaid's license in **About Feder4Mac**, with its license and third-party notices next to the library.

### Changed
- **Mermaid 12.4.1** (was 11.17.2), the same file as Feder for Linux. Pie charts use the GNOME palette in light and dark mode, like on Linux.
- The diagram section of the introduction is now the same as in Feder for Linux.
- Open Recent and automatic saving stay the macOS ones; the README explains the differences from Linux.

## [1.1.0] – 2026-12-06

### Added
- **Mermaid diagrams:** ```` ```mermaid ```` code blocks are shown as diagrams in the preview, in light and dark mode, with the error message at the block when a diagram is invalid. Mermaid 11.17.2 ships with the app; nothing is loaded from the internet and scripts in the document still never run.
- **Diagrams in every export:** PDF and HTML contain them as vector graphics (the HTML file needs neither Mermaid nor the internet), Word and OpenDocument as images.
- The introduction shows a small example diagram.

## [1.0.1] – 2026-12-03

### Fixed
- **Export shortcut:** ⌘E did nothing, because macOS uses it for Edit → Find → Use Selection for Find. Export… is now **⇧⌘E** (menu, toolbar tooltip, introduction and README updated).

## [1.0.0] – 2026-11-29

First release: the native macOS version of [Feder](https://github.com/netlusche/Feder), with the features of Feder 1.1.0.

### Added
- **Editor** with Markdown highlighting in a narrow column, list continuation (`-`, `1.`, `> `, task lists), find, zoom and statistics (line, column, words, characters, reading time; compact in narrow windows).
- **Formatting bar** in three groups (text, structure, insert) and a Format menu with the shortcuts of Feder, using ⌘ instead of Ctrl.
- **Live preview** with editor-only, split and preview-only views, scroll sync with the editor, local images, tables, task lists, footnotes and code blocks, dark mode.
- **Focus mode** (⌘D): only the current sentence stays bright, typewriter scrolling.
- **Hemingway mode** (⇧⌘H): deleting, cutting, overwriting, drag and drop within the text and undo are disabled.
- **Export** to PDF (A4, via WebKit) and HTML, and to Word and OpenDocument through pandoc from Homebrew (optional).
- **English and German** following the system language, with proper plurals.
- **Introduction** on the first launch and from Help → Show Introduction.
- Light and dark mode, full screen, tabs and the usual macOS document handling.
- Universal binary for Apple silicon and Intel; release build as a DMG (`tools/build-release.sh`), locally signed.

### Differences from Feder for Linux
- No separate Markdown export; use File → Duplicate or Save As.
- No language menu; the language is set per app in System Settings.
- Images from the internet are never loaded, also not for Word and OpenDocument export.
- Quote is ⌘' (⇧⌘Q logs out on macOS), switch view is ⌥⌘P (⌘P is Print), full screen is ⌃⌘F.

[1.3.0]: https://github.com/netlusche/Feder4Mac/releases/tag/v1.3.0
[1.1.0]: https://github.com/netlusche/Feder4Mac/releases/tag/1.1.0
[1.0.1]: https://github.com/netlusche/Feder4Mac/releases/tag/v1.0.1
[1.0.0]: https://github.com/netlusche/Feder4Mac/releases/tag/v1.0.0
