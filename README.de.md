<p align="center">
  <img src="design/AppIcon.svg" width="112" alt="Feder4Mac-Icon">
</p>

<h1 align="center">Feder4Mac</h1>

<p align="center">
  <b>Ruhig schreiben in Markdown, jetzt nativ auf dem Mac.</b><br>
  Live-Vorschau, Fokus-Modus, Hemingway-Modus und Export nach PDF, HTML, Word und OpenDocument,<br>
  als native macOS-App in Swift und SwiftUI. Ohne Telemetrie, ohne Netzwerk, auf Deutsch und Englisch.
</p>

<p align="center">
  <a href="README.md">🇬🇧 English version</a>
</p>

<p align="center">
  <img alt="Version 1.0.1" src="https://img.shields.io/badge/Version-1.0.1-2ec27e">
  <img alt="Lizenz MIT" src="https://img.shields.io/badge/Lizenz-MIT-3584e4">
  <img alt="macOS 14+" src="https://img.shields.io/badge/macOS-14%2B-555?logo=apple&logoColor=white">
  <img alt="Universal" src="https://img.shields.io/badge/Universal-Apple%20Silicon%20%7C%20Intel-555">
  <img alt="Swift und SwiftUI" src="https://img.shields.io/badge/Swift-SwiftUI-f05138?logo=swift&logoColor=white">
  <img alt="Sprachen Deutsch und Englisch" src="https://img.shields.io/badge/Sprachen-DE%20%7C%20EN-6b7280">
</p>

<p align="center">
  <img src="docs/screenshots/de/editor-light.png" width="860" alt="Feder4Mac mit Editor und Vorschau">
</p>

Feder4Mac ist die Mac-Version von [Feder](https://github.com/netlusche/Feder), dem Markdown-Editor für Linux. Beide Apps haben denselben Funktionsumfang, teilen sich aber keinen Code: Feder4Mac ist von Grund auf in Swift geschrieben und fühlt sich an wie eine Mac-App.

---

## Inhalt

- [Features](#features)
- [Screenshots](#screenshots)
- [Voraussetzungen](#voraussetzungen)
- [Installation](#installation)
- [Erster Start: Gatekeeper](#erster-start-gatekeeper)
- [Aus dem Quellcode bauen](#aus-dem-quellcode-bauen)
- [Aktualisieren und Deinstallieren](#aktualisieren-und-deinstallieren)
- [Sprache](#sprache)
- [Tastenkürzel](#tastenkürzel)
- [Export im Detail](#export-im-detail)
- [Datenschutz](#datenschutz)
- [Abgleich mit Feder (Linux)](#abgleich-mit-feder-linux)
- [Projektstruktur](#projektstruktur)
- [Bekannte Grenzen](#bekannte-grenzen)
- [Roadmap](#roadmap)
- [Lizenz](#lizenz)

## Features

### ✍️ Schreiben
- Markdown-Hervorhebung in einer schmalen, mittigen Textspalte mit SF Mono
- Listen setzen sich mit Return fort (`-`, `*`, `+`, `1.`, Aufgaben `- [ ]`, Zitate `> `), ein leerer Punkt beendet die Liste
- Suchen mit ⌘F, Schriftgröße mit ⌘+, ⌘− und ⌘0
- Statistik unten rechts: Zeile, Spalte, Wörter, Zeichen und Lesezeit, in schmalen Fenstern kompakt (Klick wechselt die Anzeige)
- **Schreibziel** (anfangs aus, einschalten in den **Einstellungen**, ⌘,): ein Wortziel, 1.000 Wörter, wenn du kein anderes festlegst, angezeigt als „420 / 1.000 Wörter“ mit einem schmalen Fortschrittsbalken: gedämpftes Rot, ab 50 % Gelb, Grün, sobald das Ziel erreicht ist. Gezählt wird das ganze Dokument oder nur, was du in dieser Sitzung geschrieben hast; beim Erreichen erscheint einmal ein kurzer Hinweis
- Der Cursor steht wieder dort, wo du aufgehört hast, wenn du ein Dokument erneut öffnest

### 🧰 Formatierungsleiste
Unten links in drei Gruppen, jeder Knopf zeigt sein Kürzel als Tooltip:
- **Text:** fett, kursiv, durchgestrichen
- **Struktur:** Überschrift 1 bis 3, Aufzählung, nummerierte Liste, Aufgabenliste, Zitat
- **Einfügen:** Link, Bild (mit Pfad relativ zum Dokument), Tabelle, Codeblock, Diagramm (ein Beispiel-Flussdiagramm, oder die Auswahl wird zum Diagrammblock)

Alle Befehle gibt es auch im Menü **Format**.

### 👁️ Live-Vorschau
- Drei Ansichten: nur Editor, Editor und Vorschau, nur Vorschau (Umschalter oben rechts, ⌥⌘P)
- Die Vorschau folgt beim Scrollen der Stelle, die im Editor oben steht
- Tabellen, Aufgabenlisten, Fußnoten, Codeblöcke und lokale Bilder werden dargestellt
- **Mermaid-Diagramme:** ```` ```mermaid ````-Codeblöcke (oder pandocs ```` ```{.mermaid} ````) werden zu Diagrammen (Flussdiagramm, Sequenz, Klassen, Zustände, Gantt, Mindmap, Torte und mehr), hell und dunkel, Tortendiagramme in der GNOME-Palette wie unter Linux. Mermaid ist in der App enthalten, nichts wird aus dem Internet geladen
- Links öffnen im Standardbrowser, Fußnoten springen innerhalb der Vorschau
- Dunkelmodus ohne hellen Streifen, auch bei kurzen Dokumenten

### 🎯 Fokus-Modus
⌘D: Nur der Satz, an dem du gerade schreibst, bleibt hell. Die Zeile bleibt mittig wie bei einer Schreibmaschine. Feder4Mac blendet dabei die Vorschau und die Formatierungsleiste aus.

### 🚫 Hemingway-Modus
⇧⌘H: Löschen, Ausschneiden, Überschreiben einer Auswahl, Verschieben per Drag & Drop und Widerrufen sind gesperrt, mit einem freundlichen Hinweis. Erst schreiben, später redigieren.

### 📤 Export
- **PDF** (A4, wie die Vorschau, ohne LaTeX) und **HTML** direkt aus der App
- **Word (.docx)** und **OpenDocument (.odt)** über [pandoc](https://pandoc.org), falls installiert
- Mermaid-Diagramme kommen in jedem Format mit
- ⇧⌘E öffnet den Export-Dialog mit Formatauswahl

### 🌍 Zwei Sprachen
Deutsch und Englisch, nach Systemsprache, Englisch als Rückfall. Einzahl und Mehrzahl werden sauber unterschieden („1 Wort“, „2 Wörter“).

### ✨ Rundherum
- Hell- und Dunkelmodus nach System, Vollbild, Tabs, Zuletzt geöffnet, automatisches Sichern mit Versionen (Ablage → Zurücksetzen auf) und das Wiederöffnen der Fenster der letzten Sitzung: alles, was macOS-Dokument-Apps können
- Einführung beim ersten Start, jederzeit wieder unter **Hilfe → Einführung anzeigen**
- Flüssig auch bei langen Texten: getestet mit einer Arbeit von 40.000 Wörtern (über 150 Seiten)

## Screenshots

| Dunkelmodus | Fokus-Modus |
|---|---|
| <img src="docs/screenshots/de/editor-dark.png" alt="Dunkelmodus" width="420"> | <img src="docs/screenshots/de/focus-dark.png" alt="Fokus-Modus" width="420"> |
| **Vorschau mit Tabelle und Code** | **Exportiertes PDF** |
| <img src="docs/screenshots/de/preview-light.png" alt="Vorschau mit Tabelle, Code und Bild" width="420"> | <img src="docs/screenshots/de/pdf-export.png" alt="Exportiertes PDF" width="300"> |

## Voraussetzungen

- **macOS 14 Sonoma** oder neuer
- **Mac mit Apple Silicon oder Intel** (Universal Binary). Die Intel-Variante ist unter Rosetta getestet, nicht auf echter Intel-Hardware.
- Optional für Word und OpenDocument: **pandoc**, am einfachsten über [Homebrew](https://brew.sh):
  ```bash
  brew install pandoc
  ```

## Installation

1. Lade `Feder4Mac-1.0.1.dmg` von der [Release-Seite](https://github.com/netlusche/Feder4Mac/releases) herunter.
2. Öffne die DMG und ziehe **Feder4Mac** auf **Programme**.
3. Beim ersten Start musst du Gatekeeper einmal bestätigen, siehe nächster Abschnitt.

## Erster Start: Gatekeeper

Feder4Mac ist signiert, aber nicht von Apple notarisiert, denn dafür wäre ein kostenpflichtiger Apple-Developer-Account nötig. Deshalb blockiert macOS den ersten Start einer heruntergeladenen Kopie mit dem Hinweis, dass Apple die App nicht auf Schadsoftware prüfen konnte. Den früheren Weg „Rechtsklick → Öffnen“ gibt es seit macOS 15 nicht mehr. So geht es:

1. Starte Feder4Mac aus **Programme**. Es erscheint die Warnung, klicke auf **Fertig**.
2. Öffne **Systemeinstellungen → Datenschutz & Sicherheit** und scrolle ganz nach unten zum Abschnitt **Sicherheit**.
3. Bei „Feder4Mac wurde blockiert …“ klickst du auf **Dennoch öffnen**.
4. macOS startet Feder4Mac erneut und fragt noch einmal. Klicke wieder auf **Dennoch öffnen**.
5. Bestätige mit **Passwort oder Touch ID**. Feder4Mac startet, und ab jetzt öffnet es ganz normal.

**Wenn Feder4Mac danach nur im Dock hüpft:** Dann wurde die Passwort- oder Touch-ID-Abfrage nicht abgeschlossen, etwa weil das Fenster hinter einem anderen lag. macOS bleibt dann in diesem Zustand stehen. So kommst du heraus:

1. Rechtsklick auf das Symbol im Dock, ⌥ gedrückt halten, **Sofort beenden**.
2. Feder4Mac aus **Programme** in den Papierkorb legen und den Mac neu starten.
3. Neu installieren und die Schritte oben noch einmal gehen.

**Alternative im Terminal**, wenn du weißt, was du tust: Entferne die Markierung „aus dem Internet geladen“, **bevor** du die DMG öffnest:

```bash
xattr -d com.apple.quarantine ~/Downloads/Feder4Mac-1.3.0.dmg
```

Danach prüft Gatekeeper die App nicht, und Feder4Mac startet ohne Rückfrage. Hast du Feder4Mac vorher schon einmal gestartet, hilft der Befehl allein nicht mehr; geh dann wie unter „Wenn Feder4Mac nur im Dock hüpft“ vor.

## Aus dem Quellcode bauen

Du brauchst **Xcode 26** oder neuer.

```bash
git clone https://github.com/netlusche/Feder4Mac.git
cd Feder4Mac
open Feder4Mac.xcodeproj
```

In Xcode als Ziel „My Mac“ wählen und mit ⌘R starten. Beim ersten Öffnen lädt Xcode das Paket [swift-cmark](https://github.com/swiftlang/swift-cmark) (Markdown-Parser).

Oder im Terminal:

```bash
xcodebuild -quiet -project Feder4Mac.xcodeproj -scheme Feder4Mac -configuration Debug -derivedDataPath build/DerivedData -destination 'platform=macOS' build
open build/DerivedData/Build/Products/Debug/Feder4Mac.app
```

Eine fertige DMG wie auf der Release-Seite baut:

```bash
tools/build-release.sh
```

Das Ergebnis liegt in `dist/`. Signiert wird lokal („Sign to Run Locally“), ein Developer-Account ist nicht nötig.

## Aktualisieren und Deinstallieren

- **Aktualisieren:** neue DMG laden und Feder4Mac in **Programme** ersetzen. Weil die App nicht notarisiert ist, behandelt macOS jede neue Version wie einen neuen Download: Beim ersten Start gehst du die Schritte unter [Gatekeeper](#erster-start-gatekeeper) noch einmal durch (**Trotzdem öffnen** unter Datenschutz & Sicherheit). Hüpft Feder4Mac nach einem Update nur im Dock, beende es sofort und **starte den Mac neu**; macOS wartet dann auf eine Freigabe, die nicht mehr angezeigt wird, und erst ein Neustart löst das. Die Quarantäne zu entfernen oder neu zu installieren hilft in dem Fall nicht.
- **Deinstallieren:** Feder4Mac aus **Programme** in den Papierkorb legen. Die Einstellungen (Ansicht, Schriftgröße, letztes Exportformat, Schreibziel, Cursorpositionen) entfernst du so:

  ```bash
  defaults delete io.github.netlusche.Feder4Mac
  ```

## Sprache

Feder4Mac folgt der Systemsprache: Deutsch auf deutschen Systemen, sonst Englisch. Eine andere Sprache nur für Feder4Mac stellst du in den **Systemeinstellungen → Allgemein → Sprache & Region → Apps** ein. Danach Feder4Mac neu starten. Anders als unter Linux gibt es dafür kein eigenes Menü, damit Feder4Mac und die Systemdialoge (Sichern, Öffnen, Drucken) immer dieselbe Sprache sprechen.

## Tastenkürzel

| Aktion | Kürzel |
|---|---|
| Fett / Kursiv / Inline-Code | ⌘B / ⌘I / ⇧⌘C |
| Durchgestrichen | ⇧⌘X |
| Überschrift 1 bis 3 | ⌘1 / ⌘2 / ⌘3 |
| Aufzählung / Nummerierte Liste / Aufgabenliste | ⇧⌘L / ⇧⌘N / ⇧⌘O |
| Zitat | ⌘' |
| Link / Bild / Tabelle | ⌘K / ⇧⌘I / ⇧⌘T |
| Codeblock / Diagramm | ⌥⌘C / ⇧⌘M |
| Ansicht wechseln | ⌥⌘P |
| Fokus-Modus | ⌘D |
| Hemingway-Modus | ⇧⌘H |
| Exportieren | ⇧⌘E |
| Suchen | ⌘F |
| Schrift größer / kleiner / normal | ⌘+ / ⌘− / ⌘0 |
| Vollbild | ⌃⌘F |
| Einstellungen | ⌘, |

Neu, Öffnen, Sichern, Duplizieren und Schließen haben die üblichen macOS-Kürzel. Jedes Kürzel kannst du in den **Systemeinstellungen → Tastatur → Tastaturkurzbefehle → App-Tastaturkurzbefehle** ändern.

**Hemingway mit ⇧⌘H statt ⌘H:** ⌘H blendet auf dem Mac in jeder App das Programm aus.
**Exportieren mit ⇧⌘E statt ⌘E:** ⌘E ist auf dem Mac „Auswahl für Suche verwenden“.

## Export im Detail

- **Bilder** mit relativem Pfad (`![](bild.png)`) werden aus dem Ordner der Markdown-Datei geladen, in der Vorschau ebenso wie in PDF, Word und OpenDocument. Sichere neue Dokumente deshalb einmal, bevor du Bilder einfügst.
- **PDF:** A4 mit 20 mm Rand, gesetzt wie die Vorschau, inklusive Hintergründen von Code, Tabellenköpfen und Zitaten.
- **HTML:** eine eigenständige Seite mit eingebettetem Stil. Bilder bleiben relative Pfade; lege die HTML-Datei also neben die Bilder.
- **Word und OpenDocument:** über pandoc, mit echten Formatvorlagen (Überschriften, Code) und echten Fußnoten. Ohne pandoc sind diese Formate ausgegraut und zeigen den Installationsbefehl.
- **Mermaid-Diagramme:** in PDF und HTML als Vektorgrafik (SVG, in die HTML-Datei eingebettet), in Word und OpenDocument als Bild, weil pandoc keine Diagramme zeichnen kann. Exporte sind immer hell. Ein fehlerhaftes Diagramm bleibt in Word und OpenDocument ein Codeblock und zeigt in PDF und HTML den Fehler.
- **Eine Markdown-Kopie** erzeugst du mit **Ablage → Duplizieren** oder **Sichern unter …**, dafür gibt es keinen eigenen Export.

## Datenschutz

Feder4Mac sammelt nichts und sendet nichts. Die App greift nie selbst aufs Netz:

- Die Vorschau und der PDF-Export laden **keine Bilder aus dem Internet**, sie zeigen stattdessen den Alternativtext.
- Beim Word- und OpenDocument-Export ersetzt Feder4Mac Bilder aus dem Internet vorher durch ihren Alternativtext, damit pandoc sie nicht herunterlädt.
- Skripte in Markdown-Dateien werden nie ausgeführt. Mermaid-Diagramme zeichnet die in die App eingebaute Mermaid-Kopie, im strikten Modus und getrennt von der Seite.
- Nur Links, die du selbst anklickst, öffnen sich in deinem Browser.

## Abgleich mit Feder (Linux)

Feder4Mac und Feder teilen sich keinen Code, aber diese Inhalte:

| Inhalt | Feder (Linux) | Feder4Mac | Stand |
|---|---|---|---|
| Vorschau-Stil | `data/preview.css` | `Feder4Mac/Resources/preview.css` | identische Kopie, ergänzt um `preview-mac.css` (Code-Schrift, Diagramme) |
| Einführung | `data/welcome.de.md`, `welcome.en.md` | `Feder4Mac/Resources/welcome.*.md` | wörtlich übernommen, nur Kürzel (⌘ statt Strg, ⌃⌘F statt F11) und „Menü Hilfe“ statt „Hauptmenü“ angepasst |
| App-Icon | `io.github.netlusche.Feder.svg` | `design/AppIcon.svg` | gleiches Motiv, das Papier ist die macOS-Kachel |
| Roadmap | `ROADMAP.md` | `ROADMAP.md` | gleiche Versionen und gleicher Plan, mit dem, was jeder Punkt auf dem Mac braucht |
| Deutsche Begriffe | `po/de.po` | `Feder4Mac/Localizable.xcstrings` | übernommen, Mac-eigene Texte ergänzt |

Ändert sich einer dieser Inhalte in Feder, sollte er hier nachgezogen werden und umgekehrt.

| Mermaid | `data/mermaid/` | `Feder4Mac/Resources/mermaid.min.js` | dieselbe Datei (12.4.1), dieselben Tortenfarben |

Feder4Mac 1.3.0 hat die Funktionen von Feder 1.3.0. Wo macOS etwas schon selbst kann, nutzt Feder4Mac das, statt es nachzubauen: **Zuletzt geöffnet**, **automatisches Sichern** und **das Wiederöffnen der letzten Dokumente** kommen von macOS (Feder4Mac ergänzt die Cursorposition); die **Sprache** stellst du pro App in den Systemeinstellungen ein, das Einstellungsfenster verweist nur dorthin. `preview.css` bleibt unverändert, die Diagramm-Stile stehen in `preview-mac.css`.

## Projektstruktur

```
Feder4Mac/
├── Feder4Mac.xcodeproj
├── Feder4Mac/
│   ├── Feder4MacApp.swift        # App, Dokumentfenster
│   ├── FederCommands.swift       # Menüleiste
│   ├── ContentView.swift         # Fenster: Editor, Vorschau, Leiste, Werkzeugleiste
│   ├── MarkdownDocument.swift    # .md-Dateien lesen und schreiben (UTF-8)
│   ├── ViewMode.swift            # Ansichten und geteilte Ansicht
│   ├── Welcome.swift             # Einführung
│   ├── Editor/                   # Textfeld, Hervorhebung, Formatierung, Fokus, Hemingway
│   ├── Preview/                  # Markdown → HTML, Vorschau, lokale Bilder
│   ├── Export/                   # PDF, HTML, pandoc, Export-Dialog
│   ├── Settings/                 # Einstellungsfenster (Schreibziel)
│   ├── Resources/                # preview.css, Einführungstexte, Mermaid, Credits
│   ├── Localizable.xcstrings     # Übersetzungen
│   └── Assets.xcassets           # App-Icon, Akzentfarbe
├── design/AppIcon.svg            # Vorlage für das App-Icon
├── tools/
│   ├── build-release.sh          # Release-Build als DMG
│   └── make-icon.swift           # App-Icon aus der SVG erzeugen
└── docs/screenshots/             # Bilder für die READMEs (en, de)
```

## Bekannte Grenzen

- **Intel ungetestet auf echter Hardware:** Die Intel-Variante wurde nur unter Rosetta geprüft.
- **Nicht notarisiert:** Beim ersten Start ist ein Schritt in den Systemeinstellungen nötig, siehe [Gatekeeper](#erster-start-gatekeeper).
- **Keine Farben in Codeblöcken** der Vorschau und des PDFs. Unter Linux färbt pandoc den Code ein.
- **Seitenumbrüche im PDF:** Eine Überschrift kann allein unten auf einer Seite stehen, weil WebKit die Regel „kein Umbruch nach Überschriften“ nicht zuverlässig beachtet. Unter Linux ist das ebenso.
- **Zwei Markdown-Dialekte:** Die Vorschau folgt CommonMark/GitHub (cmark-gfm), Word und OpenDocument entstehen mit pandocs eigenem Markdown. In Grenzfällen, etwa bei einer Liste direkt nach einem Absatz ohne Leerzeile, sehen die Ergebnisse leicht unterschiedlich aus.
- **„Bearbeitet“ nach vollständigem Widerrufen:** Nimmst du alle Änderungen zurück, zeigt das Fenster trotzdem „Bearbeitet“ und fragt beim Schließen nach.

## Roadmap

Als Nächstes, im Gleichschritt mit Feder für Linux: größere Überschriften und Markdown-Zeichen, die im Fokus- und Hemingway-Modus verschwinden (1.4.0), eine Gliederung (1.5.0), Rechtschreibprüfung und eigene Vorlagen für Word und ODT (1.6.0).

Den ausführlichen Plan mit Stand und offenen Fragen findest du in [ROADMAP.md](ROADMAP.md) (auf Englisch). Vorschläge sind als [Issue](https://github.com/netlusche/Feder4Mac/issues) willkommen.

## Lizenz

[MIT](LICENSE) © 2026 netlusche

Feder4Mac enthält [Mermaid](https://mermaid.js.org) 12.4.1 (`Feder4Mac/Resources/mermaid.min.js`, Lizenz und Hinweise zu Drittanbietern daneben), MIT-Lizenz, © 2014–2022 Knut Sveidqvist. Mermaid steht auch unter **Feder4Mac → Über Feder4Mac**.
