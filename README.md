<p align="center">
  <img src="design/AppIcon.svg" width="112" alt="Feder4Mac icon">
</p>

<h1 align="center">Feder4Mac</h1>

<p align="center">
  <b>Calm writing in Markdown, now native on the Mac.</b><br>
  Live preview, focus mode, Hemingway mode and export to PDF, HTML, Word and OpenDocument,<br>
  as a native macOS app in Swift and SwiftUI. No telemetry, no network, in English and German.
</p>

<p align="center">
  <a href="README.de.md">🇩🇪 Deutsche Version</a>
</p>

<p align="center">
  <img alt="Version 1.0.1" src="https://img.shields.io/badge/Version-1.0.1-2ec27e">
  <img alt="License MIT" src="https://img.shields.io/badge/License-MIT-3584e4">
  <img alt="macOS 14+" src="https://img.shields.io/badge/macOS-14%2B-555?logo=apple&logoColor=white">
  <img alt="Universal" src="https://img.shields.io/badge/Universal-Apple%20silicon%20%7C%20Intel-555">
  <img alt="Swift and SwiftUI" src="https://img.shields.io/badge/Swift-SwiftUI-f05138?logo=swift&logoColor=white">
  <img alt="Languages English and German" src="https://img.shields.io/badge/Languages-EN%20%7C%20DE-6b7280">
</p>

<p align="center">
  <img src="docs/screenshots/en/editor-light.png" width="860" alt="Feder4Mac with editor and preview">
</p>

Feder4Mac is the Mac version of [Feder](https://github.com/netlusche/Feder), the Markdown editor for Linux. Both apps have the same features but share no code: Feder4Mac is written from scratch in Swift and feels like a Mac app.

---

## Contents

- [Features](#features)
- [Screenshots](#screenshots)
- [Requirements](#requirements)
- [Installation](#installation)
- [First launch: Gatekeeper](#first-launch-gatekeeper)
- [Building from source](#building-from-source)
- [Updating and uninstalling](#updating-and-uninstalling)
- [Language](#language)
- [Keyboard shortcuts](#keyboard-shortcuts)
- [Export in detail](#export-in-detail)
- [Privacy](#privacy)
- [Keeping in sync with Feder (Linux)](#keeping-in-sync-with-feder-linux)
- [Project structure](#project-structure)
- [Known limitations](#known-limitations)
- [Roadmap](#roadmap)
- [License](#license)

## Features

### ✍️ Writing
- Markdown highlighting in a narrow, centred text column set in SF Mono
- Lists continue on Return (`-`, `*`, `+`, `1.`, tasks `- [ ]`, quotes `> `); an empty item ends the list
- Find with ⌘F, font size with ⌘+, ⌘− and ⌘0
- Statistics at the bottom right: line, column, words, characters and reading time, compact in narrow windows (click to switch)
- **Writing goal** (off by default, switch it on in **Settings**, ⌘,): a word goal, 1,000 unless you set another, shown as “420 / 1,000 words” with a slim progress bar: muted red, yellow from 50 %, green when the goal is reached. It counts the whole document or only the words written in this session; a short note appears once when the goal is reached
- The cursor comes back where you left it when you reopen a document

### 🧰 Formatting bar
At the bottom left in three groups; every button shows its shortcut as a tooltip:
- **Text:** bold, italic, strikethrough
- **Structure:** heading 1 to 3, bulleted list, numbered list, task list, quote
- **Insert:** link, image (with a path relative to the document), table, code block, diagram (an example flowchart, or the selection becomes a diagram block)

All commands are also in the **Format** menu.

### 👁️ Live preview
- Three views: editor only, editor and preview, preview only (switch at the top right, ⌥⌘P)
- While you scroll, the preview follows the part that is at the top of the editor
- Tables, task lists, footnotes, code blocks and local images are shown
- **Mermaid diagrams:** ```` ```mermaid ```` (or pandoc's ```` ```{.mermaid} ````) code blocks become diagrams (flowchart, sequence, class, state, Gantt, mind map, pie and more), in light and dark mode, with pie charts in the GNOME palette like on Linux. Mermaid ships with the app; nothing is loaded from the internet
- Links open in the default browser, footnotes jump within the preview
- Dark mode without a light strip, even for short documents

### 🎯 Focus mode
⌘D: only the sentence you are writing stays bright. The line stays centred, like on a typewriter. Feder4Mac hides the preview and the formatting bar meanwhile.

### 🚫 Hemingway mode
⇧⌘H: deleting, cutting, typing over a selection, moving text by drag and drop and undo are disabled, with a friendly hint. Write first, edit later.

### 📤 Export
- **PDF** (A4, like the preview, no LaTeX) and **HTML** straight from the app
- **Word (.docx)** and **OpenDocument (.odt)** through [pandoc](https://pandoc.org), if installed
- Mermaid diagrams are included in every format
- ⇧⌘E opens the export panel with a format choice

### 🌍 Two languages
English and German, following the system language, with English as the fallback. Singular and plural are handled properly (“1 word”, “2 words”).

### ✨ All around
- Light and dark mode following the system, full screen, tabs, Open Recent, automatic saving with versions (File → Revert To) and reopening the windows of the last session: everything macOS document apps do
- Introduction on the first launch, available again any time under **Help → Show Introduction**
- Smooth with long texts too: tested with a 40,000-word thesis (more than 150 pages)

## Screenshots

| Dark mode | Focus mode |
|---|---|
| <img src="docs/screenshots/en/editor-dark.png" alt="Dark mode" width="420"> | <img src="docs/screenshots/en/focus-dark.png" alt="Focus mode" width="420"> |
| **Preview with table and code** | **Exported PDF** |
| <img src="docs/screenshots/en/preview-light.png" alt="Preview with table, code and image" width="420"> | <img src="docs/screenshots/en/pdf-export.png" alt="Exported PDF" width="300"> |

## Requirements

- **macOS 14 Sonoma** or later
- **Mac with Apple silicon or Intel** (universal binary). The Intel version is tested under Rosetta, not on real Intel hardware.
- Optional for Word and OpenDocument: **pandoc**, easiest through [Homebrew](https://brew.sh):
  ```bash
  brew install pandoc
  ```

## Installation

1. Download `Feder4Mac-1.0.1.dmg` from the [releases page](https://github.com/netlusche/Feder4Mac/releases).
2. Open the DMG and drag **Feder4Mac** onto **Applications**.
3. On the first launch you confirm Gatekeeper once, see the next section.

## First launch: Gatekeeper

Feder4Mac is signed but not notarised by Apple, which would require a paid Apple Developer account. That is why macOS blocks the first launch of a downloaded copy and says that Apple could not check the app for malicious software. The old “right-click → Open” trick no longer exists since macOS 15. Instead:

1. Launch Feder4Mac from **Applications**. When the warning appears, click **Done**.
2. Open **System Settings → Privacy & Security** and scroll all the way down to **Security**.
3. Next to “Feder4Mac was blocked …” click **Open Anyway**.
4. macOS launches Feder4Mac again and asks once more. Click **Open Anyway** again.
5. Confirm with your **password or Touch ID**. Feder4Mac starts, and from now on it opens normally.

**If Feder4Mac then only bounces in the Dock:** the password or Touch ID prompt was not completed, for example because the window was hidden behind another one. macOS then stays stuck in that state. To get out of it:

1. Right-click the icon in the Dock, hold ⌥ and choose **Force Quit**.
2. Move Feder4Mac from **Applications** to the Bin and restart your Mac.
3. Install it again and repeat the steps above.

**Alternative in Terminal**, if you know what you are doing: remove the “downloaded from the internet” mark **before** you open the DMG:

```bash
xattr -d com.apple.quarantine ~/Downloads/Feder4Mac-1.3.0.dmg
```

Gatekeeper then does not check the app, and Feder4Mac starts without asking. If you have already launched Feder4Mac once, this command alone no longer helps; follow “If Feder4Mac only bounces in the Dock” instead.

## Building from source

You need **Xcode 26** or later.

```bash
git clone https://github.com/netlusche/Feder4Mac.git
cd Feder4Mac
open Feder4Mac.xcodeproj
```

In Xcode choose “My Mac” as the destination and press ⌘R. On first opening, Xcode downloads the [swift-cmark](https://github.com/swiftlang/swift-cmark) package (the Markdown parser).

Or in Terminal:

```bash
xcodebuild -quiet -project Feder4Mac.xcodeproj -scheme Feder4Mac -configuration Debug -derivedDataPath build/DerivedData -destination 'platform=macOS' build
open build/DerivedData/Build/Products/Debug/Feder4Mac.app
```

To build a DMG like the one on the releases page:

```bash
tools/build-release.sh
```

The result is in `dist/`. It is signed locally (“Sign to Run Locally”); no developer account is needed.

## Updating and uninstalling

- **Update:** download the new DMG and replace Feder4Mac in **Applications**. Because the app is not notarised, macOS treats every new version as a new download: on the first launch go through the [Gatekeeper](#first-launch-gatekeeper) steps again (**Open Anyway** in Privacy & Security). If Feder4Mac only bounces in the Dock after an update, force quit it and **restart your Mac**; macOS keeps waiting for an approval that is no longer shown, and only a restart clears that. Removing the quarantine mark or reinstalling does not help then.
- **Uninstall:** move Feder4Mac from **Applications** to the Bin. To remove the settings too (view, font size, last export format, writing goal, cursor positions):

  ```bash
  defaults delete io.github.netlusche.Feder4Mac
  ```

## Language

Feder4Mac follows the system language: German on German systems, English otherwise. To use another language just for Feder4Mac, go to **System Settings → General → Language & Region → Applications**, then restart Feder4Mac. Unlike on Linux there is no menu for this, so that Feder4Mac and the system panels (Save, Open, Print) always use the same language.

## Keyboard shortcuts

| Action | Shortcut |
|---|---|
| Bold / italic / inline code | ⌘B / ⌘I / ⇧⌘C |
| Strikethrough | ⇧⌘X |
| Heading 1 to 3 | ⌘1 / ⌘2 / ⌘3 |
| Bulleted / numbered / task list | ⇧⌘L / ⇧⌘N / ⇧⌘O |
| Quote | ⌘' |
| Link / image / table | ⌘K / ⇧⌘I / ⇧⌘T |
| Code block / diagram | ⌥⌘C / ⇧⌘M |
| Switch view | ⌥⌘P |
| Focus mode | ⌘D |
| Hemingway mode | ⇧⌘H |
| Export | ⇧⌘E |
| Find | ⌘F |
| Font larger / smaller / normal | ⌘+ / ⌘− / ⌘0 |
| Full screen | ⌃⌘F |
| Settings | ⌘, |

New, Open, Save, Duplicate and Close use the usual macOS shortcuts. You can change any shortcut in **System Settings → Keyboard → Keyboard Shortcuts → App Shortcuts**.

**Hemingway on ⇧⌘H rather than ⌘H:** on the Mac, ⌘H hides the app in every application.
**Export on ⇧⌘E rather than ⌘E:** on the Mac, ⌘E is “Use Selection for Find”.

## Export in detail

- **Images** with a relative path (`![](image.png)`) are loaded from the folder of the Markdown file, in the preview as well as in PDF, Word and OpenDocument. So save new documents once before adding images.
- **PDF:** A4 with 20 mm margins, set like the preview, including the backgrounds of code, table headers and quotes.
- **HTML:** a standalone page with embedded styles. Images stay relative paths, so keep the HTML file next to the images.
- **Word and OpenDocument:** through pandoc, with real styles (headings, code) and real footnotes. Without pandoc these formats are greyed out and show the install command.
- **Mermaid diagrams:** in PDF and HTML as vector graphics (SVG, embedded in the HTML file), in Word and OpenDocument as images, because pandoc cannot draw diagrams. Exports are always light. A diagram with an error stays a code block in Word and OpenDocument and shows the error in PDF and HTML.
- **A Markdown copy** is made with **File → Duplicate** or **Save As …**; there is no separate export for it.

## Privacy

Feder4Mac collects nothing and sends nothing. The app never goes online on its own:

- The preview and the PDF export **do not load images from the internet**; they show the alternative text instead.
- For Word and OpenDocument, Feder4Mac replaces images from the internet with their alternative text first, so pandoc does not download them.
- Scripts in Markdown files never run. Mermaid diagrams are drawn by the copy of Mermaid built into the app, in strict mode and separately from the page.
- Only links you click yourself open in your browser.

## Keeping in sync with Feder (Linux)

Feder4Mac and Feder share no code, but they share this content:

| Content | Feder (Linux) | Feder4Mac | State |
|---|---|---|---|
| Preview style | `data/preview.css` | `Feder4Mac/Resources/preview.css` | identical copy, plus `preview-mac.css` (code font, diagrams) |
| Introduction | `data/welcome.de.md`, `welcome.en.md` | `Feder4Mac/Resources/welcome.*.md` | taken over word for word; only the shortcuts (⌘ instead of Ctrl, ⌃⌘F instead of F11) and “Help menu” instead of “main menu” are adapted |
| App icon | `io.github.netlusche.Feder.svg` | `design/AppIcon.svg` | same motif, the paper is the macOS tile |
| Roadmap | `ROADMAP.md` | `ROADMAP.md` | same versions and plan, with what each point needs on the Mac |
| German terms | `po/de.po` | `Feder4Mac/Localizable.xcstrings` | taken over, Mac-only texts added |

When any of this changes in Feder, it should be updated here as well, and the other way round.

| Mermaid | `data/mermaid/` | `Feder4Mac/Resources/mermaid.min.js` | the same file (12.4.1), same pie colours |

Feder4Mac 1.3.0 has the features of Feder 1.3.0. Where macOS already does something itself, Feder4Mac uses that instead of rebuilding it: **Open Recent**, **automatic saving** and **reopening the last documents** come from macOS (Feder4Mac adds the cursor position); the **language** is set per app in System Settings, so the Settings window only points there. `preview.css` stays untouched; the diagram styles are in `preview-mac.css`.

## Project structure

```
Feder4Mac/
├── Feder4Mac.xcodeproj
├── Feder4Mac/
│   ├── Feder4MacApp.swift        # app, document windows
│   ├── FederCommands.swift       # menu bar
│   ├── ContentView.swift         # window: editor, preview, bar, toolbar
│   ├── MarkdownDocument.swift    # reading and writing .md files (UTF-8)
│   ├── ViewMode.swift            # view modes and split view
│   ├── Welcome.swift             # introduction
│   ├── Editor/                   # text view, highlighting, formatting, focus, Hemingway
│   ├── Preview/                  # Markdown → HTML, preview, local images
│   ├── Export/                   # PDF, HTML, pandoc, export panel
│   ├── Settings/                 # settings window (writing goal)
│   ├── Resources/                # preview.css, introduction texts, Mermaid, credits
│   ├── Localizable.xcstrings     # translations
│   └── Assets.xcassets           # app icon, accent colour
├── design/AppIcon.svg            # source of the app icon
├── tools/
│   ├── build-release.sh          # release build as a DMG
│   └── make-icon.swift           # renders the app icon from the SVG
└── docs/screenshots/             # images for the READMEs (en, de)
```

## Known limitations

- **Intel not tested on real hardware:** the Intel version was only checked under Rosetta.
- **Not notarised:** the first launch needs one step in System Settings, see [Gatekeeper](#first-launch-gatekeeper).
- **No colours in code blocks** in the preview and the PDF. On Linux, pandoc colours the code.
- **Page breaks in the PDF:** a heading can end up alone at the bottom of a page, because WebKit does not reliably honour “no break after headings”. The same happens on Linux.
- **Two Markdown dialects:** the preview follows CommonMark/GitHub (cmark-gfm), Word and OpenDocument are made with pandoc’s own Markdown. In edge cases, such as a list right after a paragraph without a blank line, the results can look slightly different.
- **“Edited” after undoing everything:** if you undo all changes, the window still shows “Edited” and asks when you close it.

## Roadmap

Coming next, in step with Feder for Linux: larger headings and Markdown characters that disappear in focus and Hemingway mode (1.4.0), an outline (1.5.0), spell checking and custom templates for Word and ODT (1.6.0).

The detailed plan, with status and open questions, is in [ROADMAP.md](ROADMAP.md). Suggestions are welcome as an [issue](https://github.com/netlusche/Feder4Mac/issues).

## License

[MIT](LICENSE) © 2026 netlusche

Feder4Mac includes [Mermaid](https://mermaid.js.org) 12.4.1 (`Feder4Mac/Resources/mermaid.min.js`, license and third-party notices next to it), MIT License, © 2014–2022 Knut Sveidqvist. It is also named in **Feder4Mac → About Feder4Mac**.
