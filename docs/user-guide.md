# User guide

This guide explains how to use Markdown in PDF day to day. For installation, see the [README](../README.md).

The app's interface is in Italian. In this guide every label is written as it appears in the app, followed by its meaning in English, for example **Tema** (Theme).

## Contents

1. [The main window](#1-the-main-window)
2. [Converting files](#2-converting-files)
3. [Where the PDFs are saved](#3-where-the-pdfs-are-saved)
4. [Themes](#4-themes)
5. [The conversion list](#5-the-conversion-list)
6. [Settings](#6-settings)
7. [Writing Markdown that converts well](#7-writing-markdown-that-converts-well)
8. [Obsidian notes](#8-obsidian-notes)
9. [The COLLAB theme](#9-the-collab-theme)
10. [Keyboard shortcuts](#10-keyboard-shortcuts)
11. [Troubleshooting](#11-troubleshooting)

## 1. The main window

From top to bottom:

- **Toolbar.** **Converti file…** (Convert files…) opens a file picker. The gear icon opens Settings.
- **Drop area.** The dashed box where you drop `.md` files or folders. It turns blue while you drag something over it.
- **Quick settings.**
  - **Tema** (Theme): the look of the PDF.
  - **Salva** (Save): where the PDFs go.
  - A one-line summary of the current layout, for example *A4 · margini 2.5 × 2.5 cm · Libertinus Serif 11 pt*, and the link **Altre impostazioni…** (More settings…).
- **Conversion list.** One row per file, with its status, where the PDF was saved and how long it took.

If Pandoc or Typst are missing, an orange banner at the top says so and shows the command to install them.

## 2. Converting files

A conversion starts as soon as you add files, using the current settings. You can add them in several ways:

- Drag one or more `.md` files into the drop area.
- Drag a folder: every `.md` file directly inside it is converted (subfolders are not included).
- Click **Scegli file…** (Choose files…) or press ⌘O.
- Drop files on the app's icon in the Dock.
- In Finder, right-click a `.md` file → **Apri con** (Open With) → **Markdown in PDF**.
- In Finder, right-click a `.md` file → **Servizi** (Services) → **Converti in PDF**. If you don't see it, turn it on in System Settings → Keyboard → Keyboard Shortcuts → Services.

Files are converted one at a time, in the order you added them. Only files ending in `.md` or `.markdown` are taken; anything else is ignored.

## 3. Where the PDFs are saved

Choose it in **Salva** (Save) in the main window, or in Settings → **Generale** (General):

| Option | What happens |
|---|---|
| **Nella stessa cartella del file .md** (Next to the .md file) | `notes.md` becomes `notes.pdf` in the same folder. This is the default. |
| **In una cartella fissa** (In a fixed folder) | Every PDF goes to a folder you pick. The first time, the app asks you to choose it. **Cambia…** (Change…) picks another one; the folder icon opens it in Finder. |
| **Chiedi ogni volta** (Ask every time) | A Save dialog opens for each file. Pressing Cancel skips that file. |

If a PDF with the same name already exists, Settings → Generale → **Se il PDF esiste già** (If the PDF already exists) decides what happens:

- **Sostituiscilo** (Replace it): the old PDF is overwritten. This is the default.
- **Crea una copia numerata** (Make a numbered copy): the new one is saved as `notes 2.pdf`, `notes 3.pdf` and so on.

## 4. Themes

| Theme | Look |
|---|---|
| **Classico** (Classic) | Serif font (Libertinus Serif), code on a light grey background. A plain academic document. |
| **GitHub** | Like a README on GitHub: Helvetica Neue, code coloured with GitHub's palette on grey rounded blocks, level 1 and 2 headings underlined by a thin rule, grey bar beside quotes, tables with a grey header row. |
| **Moderno** (Modern) | Avenir Next, blue headings, code blocks with a blue bar on the left. |
| **COLLAB** | The COLLAB lab's house style: cover page with table of contents, numbered sections in amber, coloured boxes, a navy and amber bar at the bottom of each page. It works differently from the others: see [section 9](#9-the-collab-theme). |

Code is coloured when you tell Markdown the language after the opening backticks:

````markdown
```python
def hello():
    print("ciao")
```
````

Without the language name, the code is shown in a single colour.

## 5. The conversion list

Each row shows the file name and an icon:

| Icon | Meaning |
|---|---|
| Clock | Waiting for its turn |
| Spinner | Being converted |
| Green check | Done |
| Red cross | Failed |

Under the name of a finished file you see where the PDF was saved and how long it took. If Pandoc or Typst printed warnings (for example a missing font), a small **Avvisi** (Warnings) section appears: click it to read them. If the conversion failed, the row shows a short reason in red and a **Dettagli dell'errore** (Error details) section with the full message.

On the right of each row:

- **Apri** (Open) opens the PDF.
- The folder icon shows the PDF in Finder.
- The circular arrow converts the file again with the current settings. Handy when you've changed a setting or edited the file.

Double-click a finished row to open its PDF. Right-click a row for more:

- **Apri il PDF** (Open the PDF)
- **Mostra nel Finder** (Show in Finder)
- **Apri il file Markdown** (Open the Markdown file)
- **Converti di nuovo** (Convert again)
- **Copia il percorso del PDF** (Copy the PDF's path)
- **Togli dall'elenco** (Remove from the list)

At the bottom you see how many files are in progress, converted and failed. **Svuota elenco** (Clear list) removes finished and failed rows. It never deletes any file.

## 6. Settings

Open Settings with ⌘, or the gear icon. Changes are saved straight away and apply to the next conversion. To apply them to a file you already converted, use the circular arrow in its row.

### Generale (General)

| Setting | What it does |
|---|---|
| **Salva** (Save) | Where the PDFs go. See [section 3](#3-where-the-pdfs-are-saved). |
| **Se il PDF esiste già** (If the PDF already exists) | Replace it, or make a numbered copy. |
| **Dopo la conversione** (After converting) | **Non fare niente** (Do nothing), **Apri il PDF** (Open the PDF) or **Mostra nel Finder** (Show in Finder). If you converted more than three files at once, Open shows them in Finder instead of opening them all. |
| **Suono quando ha finito** (Sound when done) | Plays a sound when all queued files are done, and a different one if something failed. |

### Documento (Document)

| Setting | What it does |
|---|---|
| **Tema** (Theme) | Same as in the main window. |
| **Lingua del documento** (Document language) | Italian or English. It sets the hyphenation rules, the title of the table of contents (*Indice* or *Contents*), the words in "Page 2 of 10" and the date format. |
| **Formato** (Paper size) | A4, A5 or Letter. |
| **Orizzontale** (Landscape) | Turns the page sideways. |
| **Margini laterali** (Side margins) | Left and right margins, from 0.5 to 5 cm in steps of 0.25 cm. |
| **Margini sopra e sotto** (Top and bottom margins) | Same, for the top and bottom. |
| **Carattere** (Font) | **Dal tema** (From the theme) uses the theme's font. Otherwise pick one from the list. |
| **Altro carattere** (Other font) | The name of any font installed on the Mac, exactly as Font Book shows it. If filled in, it takes priority over the list. |
| **Dimensione** (Size) | Text size, from 8 to 16 pt. |
| **Interlinea** (Line spacing) | **Dal tema** (From the theme), **Compatta** (Tight), **Normale** (Normal) or **Ampia** (Wide). |
| **Testo giustificato** (Justified text) | Aligns text to both margins. Turn it off for the GitHub look. |
| **Sillabazione automatica** (Automatic hyphenation) | Splits long words at the end of a line, following the document language. |

With the COLLAB theme these options are greyed out, because that theme has its own layout and fonts.

### Struttura (Structure)

| Setting | What it does |
|---|---|
| **Usa il nome del file come titolo** (Use the file name as title) | Puts the file name as a title at the top of the PDF. A `title:` in the file's frontmatter always wins. If your note already starts with a `# Heading`, turn this off, or the title appears twice. |
| **Autore** (Author) | Shown under the title. Leave empty for none. |
| **Data** (Date) | **Nessuna** (None), **Oggi** (Today, for example *10 dicembre 2026*) or **Scritta da me** (Custom), with the text you type. |
| **Indice all'inizio** (Table of contents) | Adds a table of contents after the title. |
| **Livelli nell'indice** (Contents depth) | How many heading levels the table of contents shows, from 1 to 4. |
| **Numera le sezioni** (Number sections) | Numbers headings as 1, 1.1, 1.2… |
| **Ogni capitolo su una nuova pagina** (Each chapter on a new page) | Every level 1 heading (`#`) starts on a new page. |
| **Numeri di pagina** (Page numbers) | **Nessuno** (None), **In basso al centro** (Bottom centre), **In basso a destra** (Bottom right) or **«Pagina 2 di 10»** (Page 2 of 10). |
| **Niente numero e intestazione sulla prima pagina** (Nothing on the first page) | Hides the page number and the header on page 1. |
| **Intestazione a sinistra / a destra** (Header left / right) | Small grey text at the top of every page, for example the course name on the left and the lab on the right. Leave both empty for no header. |

With the COLLAB theme, only title, author, date and section numbering apply (see [section 9](#9-the-collab-theme)).

### Obsidian

Each switch turns one conversion on or off. They are all on by default. See [section 8](#8-obsidian-notes) for what each one does.

### Avanzate (Advanced)

| Setting | What it does |
|---|---|
| **Pandoc**, **Typst** | Paths to the programs. Leave empty to let the app find them (the grey text shows the path it found). Fill in only if you installed them somewhere unusual. |
| **Tema COLLAB** | Whether the COLLAB theme is installed. If not, run `build.sh` again. |
| **Ricontrolla** (Check again) | Looks for Pandoc, Typst and the COLLAB theme again, for example after installing them. |
| **Opzioni in più per Pandoc** (Extra Pandoc options) | Extra command-line options, separated by spaces, for example `--shift-heading-level-by=-1`. For experienced users. |
| **Conserva il file .typ** (Keep the .typ file) | Saves the intermediate Typst file next to the PDF. Useful to understand a layout problem. |
| **Ripristina le impostazioni predefinite** (Restore defaults) | Puts every setting back to its original value. |

## 7. Writing Markdown that converts well

Standard Markdown works as expected:

- headings `#` to `######`, **bold**, *italics*, ~~strikethrough~~;
- bulleted and numbered lists, also nested, and task lists `- [ ]` / `- [x]`;
- tables with `|` columns;
- links, quotes, horizontal rules;
- footnotes: `text[^1]` and, anywhere below, `[^1]: the note`;
- maths: `$E = mc^2$` inside a line, `$$ ... $$` on its own lines;
- images: `![Caption](images/diagram.png)`. Paths are relative to the `.md` file. An image with a caption, alone in its paragraph, becomes a figure with the caption under it. To set its width: `![Caption](diagram.png){width=60%}`.

A frontmatter block at the very top of the file sets the title and the other details for that document only. It takes priority over the app's settings:

```yaml
---
title: ROS 2 basics
author: Michele De Carolis
date: December 2026
---
```

## 8. Obsidian notes

Notes written in Obsidian use some syntax that plain Markdown doesn't know. The app rewrites it before converting, so you can convert notes straight from your vault:

| In Obsidian | In the PDF | Switch in Settings → Obsidian |
|---|---|---|
| `![[photo.png]]`, `![[photo.png\|300]]` | The image, 300 px wide in the second case. | Always on. **Cerca le immagini in tutto il vault** (Search the whole vault) decides where to look. |
| `[[Other note]]`, `[[Other note\|label]]` | Plain text: *Other note*, or *label*. | **Converti i collegamenti** (Convert links) |
| `![[Other note]]` (an embedded note) | The note's name in italics. The note's content is not inserted. | **Converti i collegamenti** (Convert links) |
| `> [!note] Title` and the other callouts | A quote with the title in bold. With the COLLAB theme, a coloured box. | **Converti i callout** (Convert callouts) |
| `==highlighted==` | Highlighted text. | **Converti l'evidenziato** (Convert highlights) |
| `%% comment %%` | Removed. | **Togli i commenti** (Remove comments) |

Images are searched first next to the note, then in the whole vault, that is the folder containing Obsidian's hidden `.obsidian` folder. If an image can't be found, the PDF shows *[immagine non trovata: name]* (image not found) in its place.

Nothing is rewritten inside fenced code blocks (the ones between ```` ``` ```` lines). With the COLLAB theme, image widths like `|300` are ignored.

## 9. The COLLAB theme

The COLLAB theme uses the lab's own converter (`collab-md2pdf/md2pdf.py`) instead of Pandoc and Typst. The result is a document in the lab's style, with:

- a cover page with title, subtitle, table of contents and a navy block with author and date;
- numbered sections with the number in an amber badge;
- coloured boxes for notes, tips and warnings;
- code coloured like in Visual Studio Code, and terminal commands in a dark box;
- numbered figures and listings;
- a navy and amber bar with the page number at the bottom of each page.

Most of it is set in the file's frontmatter:

```yaml
---
title: Getting started with ROS 2
subtitle: Nodes, topics and services
author: Michele De Carolis
numbers: true
---
```

Boxes are written like this:

```markdown
:::tip Remember
Source the workspace in every new terminal.
:::
```

Obsidian callouts become boxes too: `[!note]` and `[!info]` become notes, `[!tip]` tips, `[!warning]` warnings, `[!danger]` and `[!bug]` cautions, `[!important]` important.

From the app's Settings, only these apply to the COLLAB theme. Each is added only if the file doesn't already set it:

- **Usa il nome del file come titolo** (title), when the file has neither a `title:` nor a `# Heading`;
- **Autore** (author);
- **Data** (date). Without it, the theme uses the current month;
- **Numera le sezioni** (`numbers: true`);
- **Lingua del documento**, which sets the labels in Italian or English.

All the frontmatter keys, box types and code block options are in [`collab-md2pdf/README.md`](../collab-md2pdf/README.md). The file `collab-md2pdf/esempio/esempio.md` shows them all, and `esempio.pdf` is the result.

## 10. Keyboard shortcuts

| Keys | Action |
|---|---|
| ⌘O | Choose files to convert |
| ⌘, | Settings |
| ⌘W | Close the window, which also quits the app |
| Double-click a row | Open the PDF |

## 11. Troubleshooting

**"Mancano: pandoc, typst" (Missing: pandoc, typst).** In Terminal: `brew install pandoc typst`, then click **Ricontrolla** (Check again).

**"Il tema COLLAB non è installato" (COLLAB theme not installed).** Run `bash build.sh` again from the project folder. It installs Python's libraries and Chromium.

**"Pandoc non è riuscito a leggere il documento" (Pandoc couldn't read the document).** Usually a broken frontmatter block, for example a missing closing `---` or a `:` inside a value without quotes. Open **Dettagli dell'errore** to see the line.

**"Typst non è riuscito a creare il PDF" (Typst couldn't create the PDF).** Open **Dettagli dell'errore**: it names the problem, often an image in a format Typst can't read (use PNG, JPG, GIF or SVG). To dig deeper, turn on Settings → Avanzate → **Conserva il file .typ** and convert again.

**The font isn't the one I chose.** The font must be installed on the Mac and written exactly as Font Book shows it. The warning appears under **Avvisi**.

**An image is missing.** Check the path relative to the `.md` file, or for Obsidian embeds, that **Cerca le immagini in tutto il vault** is on.

**The title appears twice.** The note starts with a `# Heading` and **Usa il nome del file come titolo** is on. Turn the setting off, or remove the heading.

**macOS asks for permission to access Documents or Desktop.** Click Allow. After rebuilding the app it may ask once more, because each build counts as a new app.

**"Converti in PDF" doesn't show under Services.** Turn it on in System Settings → Keyboard → Keyboard Shortcuts → Services. If it still doesn't appear, log out and back in.
