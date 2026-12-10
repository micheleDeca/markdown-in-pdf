# Markdown in PDF

A macOS app to read, edit and convert Markdown files, including Obsidian notes:

- a **viewer**: open `.md` files in tabs and read them already formatted, or edit them with a live preview beside the text, in four styles (GitHub, Classic, Modern, COLLAB);
- a **PDF converter** with four themes: Classic, GitHub, Modern and COLLAB (the house style of the COLLAB lab, University of Bari);
- **templates of your own**: copy a theme, then change fonts and colours in a graphical editor with a live preview, or edit its CSS (preview) and Typst rules (PDF) by hand.

![The viewer with text and preview side by side](docs/images/viewer-split.png)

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

- The app opens on **Home**, with two drop areas: **Apri e leggi** (open and read) and **Converti in PDF** (convert to PDF), plus your recent files and the list of conversions.
- **To read or edit** a file, drop it on *Apri e leggi*, open it with ⌘O, drag it onto the app's Dock icon, or right-click it in Finder → Open With → Markdown in PDF. Each file opens in a new tab; the house button brings you back to Home. Choose between reading view, text and preview side by side, or text only, and pick the preview style with the palette button. Changes are saved automatically.
- **To convert** files, drop `.md` files or a whole folder on *Converti in PDF*, use right-click → Services → Converti in PDF in Finder, or click **Esporta PDF** in the viewer.
- At the top of the window, pick the theme and where to save the PDFs: next to the source file, in a fixed folder, or ask every time.
- Everything else is in Settings (⌘,): paper size and orientation, margins, font, line spacing, table of contents, section numbering, page numbers, header text, and the Obsidian options.
- With the COLLAB theme, title, subtitle, author, cover and boxes are set in the Markdown file itself: see [`collab-md2pdf/README.md`](collab-md2pdf/README.md).

## How it works

- **Viewer.** The same Obsidian clean-up, then Pandoc converts the text to HTML, shown in a web view with a GitHub-like style that follows the system's light or dark mode.
- **Classic, GitHub and Modern themes.** The app first rewrites Obsidian syntax as standard Markdown: embedded images `![[image.png]]`, internal links `[[Note|alias]]`, callouts `> [!note]`, highlights `==text==` and comments `%% … %%`. Pandoc then converts the result to Typst, and Typst renders the PDF.
- **COLLAB theme.** The file is passed to `collab-md2pdf/md2pdf.py`, which builds an HTML page with the lab's stylesheet and prints it to PDF with Chromium.
- **Templates.** Each template is a folder in `~/Library/Application Support/Markdown in PDF/Template/` with `preview.css` (the viewer's CSS), `pdf.typ` (Typst rules used in place of the theme's), or `pdf.css` for templates based on COLLAB (passed to `md2pdf.py --css`), and `template.json` (name, starting theme, font). See the [user guide](docs/user-guide.md#your-own-templates).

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
