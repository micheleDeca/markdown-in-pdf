# Markdown in PDF

A macOS app that converts Markdown files, including Obsidian notes, to PDF. It comes with four themes: Classic, GitHub, Modern and COLLAB (the house style of the COLLAB lab, University of Bari).

The app's interface is in Italian.

## Requirements

- macOS 14 (Sonoma) or later, on Apple silicon or Intel.
- Xcode Command Line Tools. If you don't have them: `xcode-select --install`
- Homebrew, from https://brew.sh. The build script uses it to install Pandoc and Typst.

Full Xcode is not needed.

## Installation

```bash
git clone https://github.com/micheleDeca/markdown-in-pdf.git
cd markdown-in-pdf
bash build.sh
```

The first run takes a few minutes: the script installs Pandoc and Typst, then Python and Chromium for the COLLAB theme (about 150 MB). When it finishes, the app opens by itself. You'll find it in `~/Applications`.

To update:

```bash
cd markdown-in-pdf
git pull
bash build.sh
```

## Usage

The full [user guide](docs/user-guide.md) explains every option. In short:

- Drag one or more `.md` files, or a whole folder, into the app window.
- You can also drop files on the app's Dock icon, use right-click → Open With → Markdown in PDF, or right-click → Services → Converti in PDF.
- At the top of the window, pick the theme and where to save the PDFs: next to the source file, in a fixed folder, or ask every time.
- Everything else is in Settings (⌘,): paper size and orientation, margins, font, line spacing, table of contents, section numbering, page numbers, header text, and the Obsidian options.
- With the COLLAB theme, title, subtitle, author, cover and boxes are set in the Markdown file itself: see [`collab-md2pdf/README.md`](collab-md2pdf/README.md).

## How it works

- **Classic, GitHub and Modern themes.** The app first rewrites Obsidian syntax as standard Markdown: embedded images `![[image.png]]`, internal links `[[Note|alias]]`, callouts `> [!note]`, highlights `==text==` and comments `%% … %%`. Pandoc then converts the result to Typst, and Typst renders the PDF.
- **COLLAB theme.** The file is passed to `collab-md2pdf/md2pdf.py`, which builds an HTML page with the lab's stylesheet and prints it to PDF with Chromium.

| File | What it is |
|---|---|
| `MarkdownInPDF.swift` | The whole app (SwiftUI, a single file) |
| `build.sh` | Builds the app and installs it in `~/Applications` |
| `Info.plist` | App metadata: name, file types, Finder service |
| `icon.swift` | Draws the app icon at build time |
| `collab-md2pdf/` | The COLLAB theme (Python) |

## Troubleshooting

- If a conversion fails, expand "Dettagli dell'errore" (error details) in that file's row to see the full message.
- If the app can't find Pandoc or Typst: `brew install pandoc typst`
- The first time you save to Documents or Desktop, macOS asks for permission to access that folder: click Allow. After each rebuild macOS may ask again.
- If "Converti in PDF" doesn't appear under Services, turn it on in System Settings → Keyboard → Keyboard Shortcuts → Services.
