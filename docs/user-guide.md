# User guide

This guide explains how to use Markdown in PDF day to day. For installation, see the [README](../README.md).

The app has two parts:

- a **viewer** for Markdown files: each file opens already formatted in its own tab, ready to read or edit;
- a **converter** that turns Markdown files into PDF, one at a time or many at once.

The app's interface is in Italian. In this guide every label is written as it appears in the app, followed by its meaning in English, for example **Tema** (Theme).

## Contents

1. [The Home window](#1-the-home-window)
2. [Reading and editing Markdown (the viewer)](#2-reading-and-editing-markdown-the-viewer)
3. [Converting files](#3-converting-files)
4. [Where the PDFs are saved](#4-where-the-pdfs-are-saved)
5. [Themes and templates](#5-themes-and-templates)
6. [The conversion list](#6-the-conversion-list)
7. [Settings](#7-settings)
8. [Writing Markdown that converts well](#8-writing-markdown-that-converts-well)
9. [Obsidian notes](#9-obsidian-notes)
10. [The COLLAB theme](#10-the-collab-theme)
11. [Keyboard shortcuts](#11-keyboard-shortcuts)
12. [Troubleshooting](#12-troubleshooting)

## 1. The Home window

When you launch the app, it opens the **Home** window. Everything starts from here: opening files to read them and converting them to PDF. The files you open appear as tabs next to Home, in the same window, like tabs in Safari.

![The Home window](images/home.png)

From top to bottom:

- **Toolbar.** **Apri…** (Open…, ⌘O) opens a file in the viewer. **Converti file…** (Convert files…, ⌘⇧O) picks files to convert. The gear icon opens Settings.
- **Two drop areas**, which turn blue while you drag something over them:
  - **Apri e leggi** (Open and read): each `.md` file you drop opens in a new tab, ready to read or edit;
  - **Converti in PDF** (Convert to PDF): each `.md` file or folder you drop is converted straight away.
- **Quick settings for the PDFs.**
  - **Tema** (Theme): the look of the PDF. Once you have templates of your own, the buttons become a menu that lists them too.
  - **Salva** (Save): where the PDFs go.
  - A one-line summary of the current layout, for example *A4 · margini 2.5 × 2.5 cm · Libertinus Serif 11 pt*, and the link **Altre impostazioni…** (More settings…).
- **Two lists**, switched with the buttons above them:
  - **File recenti** (Recent files): the files you opened lately. Click **Apri** (Open) or double-click a row to open it again, or click the arrow to convert it. Right-click for more.
  - **Conversioni** (Conversions): the files converted in this session, with their status. See [section 6](#6-the-conversion-list). The app switches to this list by itself when a conversion starts.

If Pandoc or Typst are missing, an orange banner at the top says so and shows the command to install them.

If you close Home, the **Home** button in any document brings it back, and so does the **Finestra** (Window) menu.

## 2. Reading and editing Markdown (the viewer)

Open a Markdown file in the viewer in any of these ways:

- drop it on **Apri e leggi** in Home, or pick it from **File recenti**;
- **Apri…** in Home, **File → Apri…** (Open…) or ⌘O;
- drag the file onto the app's icon in the Dock;
- in Finder, right-click the file → **Apri con** (Open With) → **Markdown in PDF**;
- double-click the file, once Markdown in PDF is the default app for `.md` files. To make it the default: in Finder select a `.md` file, press ⌘I, choose Markdown in PDF under **Apri con** (Open with) and click **Cambia tutto…** (Change All…).

**File → Nuovo** (New, ⌘N) creates an empty document.

Every file opens in a **new tab** of the same window, next to Home. Drag a tab out of the bar to give it a window of its own, or use **Finestra → Unisci tutte le finestre** (Window → Merge All Windows) to bring them back together.

![The viewer in reading mode, with the GitHub style](images/viewer-reading.png)

The toolbar of each document has:

| Button | What it does |
|---|---|
| **Home** (house icon, on the left) | Goes back to the Home tab, to open other files or convert them. |
| **Lettura** (Reading) | Shows only the formatted document, like a web page. |
| **Testo e anteprima** (Text and preview) | The Markdown text on the left, the formatted result on the right. The preview follows your typing after a short pause. |
| **Solo testo** (Text only) | Only the Markdown text, for writing without distractions. |
| **Testo a tutta larghezza** (Full-width text, ⌥⌘L) | Spreads the text across the whole width of the window instead of a column in the middle. Press it again to go back to the column. For reading on a large screen, combine it with full screen: the green button at the top left, or ⌃⌘F. |
| **Stile** (Style, palette icon) | Changes the look of the preview: **GitHub**, **Classico** (Classic, serif), **Moderno** (Modern, blue headings), **COLLAB** (the lab's fonts and navy and amber colours), or one of your templates (see [section 5](#your-own-templates)). It only changes how the file looks on screen, not the PDF. |
| **Esporta PDF** (Export PDF) | Converts the document to PDF. See below. |

![The viewer with text and preview side by side](images/viewer-split.png)

![The same document with the COLLAB preview style](images/viewer-collab.png)

Good to know:

- **Saving is automatic**, as in Pages or TextEdit. **File → Ripristina** (Revert To) goes back to an earlier version.
- If the file changes in another app, for example Obsidian, the viewer reloads it.
- The preview follows the system's light or dark appearance.
- In the preview, links to web pages open in the browser, and links to other notes, including Obsidian's `[[Note]]` links, open those notes in a new tab.
- Obsidian syntax is shown as in the PDFs: images, callouts, highlights. See [section 9](#9-obsidian-notes).
- Code is coloured, and formulas written as `$...$` or `$$...$$` are typeset.
- **Esporta PDF** converts the document with the PDF settings, including changes you haven't saved yet. The PDF goes where **Salva** (Save) says, and the conversion shows up in Home under **Conversioni**. A new document must be saved once before it can be exported.

The viewer's settings are in Settings → **Visualizzatore** (Viewer): see [section 7](#7-settings).

## 3. Converting files

A conversion starts as soon as you add files, using the current settings. You can add them in several ways:

- Drag one or more `.md` files onto **Converti in PDF** (Convert to PDF) in Home.
- Drag a folder: every `.md` file directly inside it is converted (subfolders are not included).
- Click **Scegli file…** (Choose files…) or press ⌘⇧O.
- In Home, under **File recenti**, click the arrow next to a file.
- In Finder, right-click a `.md` file → **Servizi** (Services) → **Converti in PDF**. If you don't see it, turn it on in System Settings → Keyboard → Keyboard Shortcuts → Services.
- From the viewer, click **Esporta PDF** (Export PDF).

Dropping a file on **Apri e leggi**, opening it with a double-click, **Apri con** (Open With) or the Dock icon shows it in the viewer instead of converting it.

Files are converted one at a time, in the order you added them. Only files ending in `.md` or `.markdown` are taken; anything else is ignored.

## 4. Where the PDFs are saved

Choose it in **Salva** (Save) in the main window, or in Settings → **Generale** (General):

| Option | What happens |
|---|---|
| **Nella stessa cartella del file .md** (Next to the .md file) | `notes.md` becomes `notes.pdf` in the same folder. This is the default. |
| **In una cartella fissa** (In a fixed folder) | Every PDF goes to a folder you pick. The first time, the app asks you to choose it. **Cambia…** (Change…) picks another one; the folder icon opens it in Finder. |
| **Chiedi ogni volta** (Ask every time) | A Save dialog opens for each file. Pressing Cancel skips that file. |

If a PDF with the same name already exists, Settings → Generale → **Se il PDF esiste già** (If the PDF already exists) decides what happens:

- **Sostituiscilo** (Replace it): the old PDF is overwritten. This is the default.
- **Crea una copia numerata** (Make a numbered copy): the new one is saved as `notes 2.pdf`, `notes 3.pdf` and so on.

## 5. Themes and templates

| Theme | Look |
|---|---|
| **Classico** (Classic) | Serif font (Libertinus Serif), code on a light grey background. A plain academic document. |
| **GitHub** | Like a README on GitHub: Helvetica Neue, code coloured with GitHub's palette on grey rounded blocks, level 1 and 2 headings underlined by a thin rule, grey bar beside quotes, tables with a grey header row. |
| **Moderno** (Modern) | Avenir Next, blue headings, code blocks with a blue bar on the left. |
| **COLLAB** | The COLLAB lab's house style: cover page with table of contents, numbered sections in amber, coloured boxes, a navy and amber bar at the bottom of each page. It works differently from the others: see [section 10](#10-the-collab-theme). |

Code is coloured when you tell Markdown the language after the opening backticks:

````markdown
```python
def hello():
    print("ciao")
```
````

Without the language name, the code is shown in a single colour.

### Your own templates

You can't change the four themes directly, but you can copy one and change the copy. The copy is a **template**. It has its own name and appears in the **Tema** (Theme) and **Stile** (Style) menus, after the built-in themes.

To create one, go to Settings → **Template**, click **Duplica…** (Duplicate…) next to the theme you want to start from, and give it a name. The new template straight away becomes both the theme of the PDFs and the style of the preview, and opens in the graphical editor. In the viewer, **Stile → Crea o modifica un template…** (Style → Create or edit a template…) opens the same tab.

#### The graphical editor

The **Editor del template** (Template editor) window changes a template without writing code. On the left are the controls, on the right a sample document that shows every change at once.

| Control | What it changes |
|---|---|
| **Caratteri** (Fonts): Testo, Titoli, Codice | The font of the text, of the headings and of the code, chosen among the fonts installed on the Mac. **Come il tema** (As the theme) keeps the starting theme's font. |
| **Colori** (Colours): Testo, Titoli, Link, Sfondo del codice, Intestazione delle tabelle | Turn a switch on, then pick the colour: text, headings, links, background of code blocks, header row of tables. With the switch off, the colour stays as in the starting theme. |
| **Prova il PDF** (Try the PDF) | Saves, converts the sample document with the template and opens the PDF, so you can check the PDF as well as the preview. |
| **Salva** (Save), **Annulla modifiche** (Undo changes) | Write the changes to the template's files, or go back to the last saved version. |

The colours apply to the PDF and to the preview in light mode. In dark mode the preview keeps the theme's colours, so the text stays readable.

To open the editor: Settings → **Template** → **Modifica** (Edit) → **Editor grafico…** (Graphical editor…), or, in the viewer, **Stile** → **Editor grafico di «…»** when the preview uses one of your templates. The menu at the top of the editor switches to another template.

The editor writes its rules at the end of `preview.css` and `pdf.typ` (or `pdf.css`), between two comment lines that say *Editor grafico*. It doesn't touch the rest of the files, so you can mix the two: fonts and colours in the editor, everything else by hand.

A template is a folder with these files, which you edit in any text editor:

| File | What it controls |
|---|---|
| `preview.css` | How the viewer shows your files. It is ordinary CSS: a full copy of the starting theme's style, so you can change anything, from colours and fonts to spacing, headings and code. |
| `pdf.typ` | How the PDF looks, for templates based on Classico, GitHub or Moderno. These are [Typst rules](https://typst.app/docs/reference/styling/), copied from the starting theme. For example, `#show heading: set text(fill: rgb("#143d59"))` makes the headings navy. |
| `pdf.css` | Takes the place of `pdf.typ` in templates based on COLLAB: a copy of the COLLAB style sheet, used instead of the original. |
| `template.json` | The template's name, and its default font for the PDF (`"font"`). |

In Settings → **Template**, the **Modifica** (Edit) menu next to each template opens these files. They open in Visual Studio Code if it is installed (or Zed, Sublime Text, BBEdit, CotEditor), otherwise in TextEdit. The same menu also renames, duplicates, shows in Finder or deletes the template. A deleted template goes to the Trash.

Save the file and switch back to the app: the preview updates by itself. The PDF always uses the last saved version. Page size, margins, text size, page numbers and headers stay in Settings, as with the built-in themes.

The templates are kept in `~/Library/Application Support/Markdown in PDF/Template/`, and **Apri la cartella dei template** (Open the templates folder) shows it in Finder. To share a template with a colleague, send them its folder. They put it in the same place on their Mac and click **Aggiorna l'elenco** (Refresh list).

## 6. The conversion list

The conversions are listed in Home, under **Conversioni** (Conversions). Each row shows the file name and an icon:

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
- **Apri il file Markdown nel visualizzatore** (Open the Markdown file in the viewer)
- **Converti di nuovo** (Convert again)
- **Copia il percorso del PDF** (Copy the PDF's path)
- **Togli dall'elenco** (Remove from the list)

At the bottom you see how many files are in progress, converted and failed. **Svuota elenco** (Clear list) removes finished and failed rows. It never deletes any file.

## 7. Settings

Open Settings with ⌘, or the gear icon. Changes are saved straight away and apply to the next conversion. To apply them to a file you already converted, use the circular arrow in its row.

### Generale (General)

| Setting | What it does |
|---|---|
| **Salva** (Save) | Where the PDFs go. See [section 4](#4-where-the-pdfs-are-saved). |
| **Se il PDF esiste già** (If the PDF already exists) | Replace it, or make a numbered copy. |
| **Dopo la conversione** (After converting) | **Non fare niente** (Do nothing), **Apri il PDF** (Open the PDF) or **Mostra nel Finder** (Show in Finder). If you converted more than three files at once, Open shows them in Finder instead of opening them all. |
| **Suono quando ha finito** (Sound when done) | Plays a sound when all queued files are done, and a different one if something failed. |

### Documento (Document)

![The Document settings](images/settings-document.png)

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

With the COLLAB theme, only title, author, date and section numbering apply (see [section 10](#10-the-collab-theme)).

### Obsidian

Each switch turns one conversion on or off. They are all on by default. See [section 9](#9-obsidian-notes) for what each one does.

### Visualizzatore (Viewer)

| Setting | What it does |
|---|---|
| **Stile** (Style), preview | The look of the preview: GitHub, Classico, Moderno, COLLAB or one of your templates. Same as the palette button in the toolbar. |
| **All'apertura mostra** (When opening, show) | The view a file opens in: reading, text and preview, or text only. Switching view in a window changes this too. |
| **Dimensione del testo** (Text size), preview | Size of the text in the preview, from 12 to 24 px. |
| **Larghezza del testo** (Text width) | How wide the text column is in the preview: narrow, medium, wide, or the whole window. The full-width button in the viewer's toolbar switches between the whole window and the last column width chosen. |
| **Dimensione del testo** (Text size), editor | Size of the Markdown text when editing, from 10 to 24 pt. |

### Template

| Setting | What it does |
|---|---|
| **I tuoi template** (Your templates) | Your templates, each with the theme it started from and whether it is in use. **Modifica** (Edit) opens the graphical editor or its files, or renames, duplicates, shows in Finder or deletes it. |
| **Template inclusi** (Built-in templates) | The four built-in themes. **Duplica…** (Duplicate…) creates a template from one of them and opens it in the graphical editor. |
| **Apri la cartella dei template** (Open the templates folder) | Shows the folder of your templates in Finder. |
| **Aggiorna l'elenco** (Refresh list) | Reads the folder again, for example after you copy in a template from a colleague. |

See [Your own templates](#your-own-templates).

### Avanzate (Advanced)

| Setting | What it does |
|---|---|
| **Pandoc**, **Typst** | Paths to the programs. Leave empty to let the app find them (the grey text shows the path it found). Fill in only if you installed them somewhere unusual. |
| **Tema COLLAB** | Whether the COLLAB theme is installed. If not, run `build.sh` again. |
| **Ricontrolla** (Check again) | Looks for Pandoc, Typst and the COLLAB theme again, for example after installing them. |
| **Opzioni in più per Pandoc** (Extra Pandoc options) | Extra command-line options, separated by spaces, for example `--shift-heading-level-by=-1`. For experienced users. |
| **Conserva il file .typ** (Keep the .typ file) | Saves the intermediate Typst file next to the PDF. Useful to understand a layout problem. |
| **Ripristina le impostazioni predefinite** (Restore defaults) | Puts every setting back to its original value. |

### Informazioni (About)

The app's version and author, with a link to this repository. The same details appear in **Markdown in PDF → Informazioni su Markdown in PDF** (About Markdown in PDF).

![The About tab](images/settings-about.png)

## 8. Writing Markdown that converts well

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

## 9. Obsidian notes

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

## 10. The COLLAB theme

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

## 11. Keyboard shortcuts

| Keys | Action |
|---|---|
| ⌘O | Open a Markdown file in the viewer |
| ⌘N | New Markdown document |
| ⌘S | Save (the viewer also saves by itself) |
| ⌘⇧O | Choose files to convert to PDF |
| ⌘, | Settings |
| ⌘W | Close the window |
| ⌥⌘L | In the viewer: text across the whole window, or back to a column |
| ⌃⌘F | Full screen |
| Double-click a row of the conversion list | Open the PDF |

## 12. Troubleshooting

**"Mancano: pandoc, typst" (Missing: pandoc, typst).** In Terminal: `brew install pandoc typst`, then click **Ricontrolla** (Check again).

**"Il tema COLLAB non è installato" (COLLAB theme not installed).** Run `bash build.sh` again from the project folder. It installs Python's libraries and Chromium.

**"Pandoc non è riuscito a leggere il documento" (Pandoc couldn't read the document).** Usually a broken frontmatter block, for example a missing closing `---` or a `:` inside a value without quotes. Open **Dettagli dell'errore** to see the line.

**"Typst non è riuscito a creare il PDF" (Typst couldn't create the PDF).** Open **Dettagli dell'errore**: it names the problem, often an image in a format Typst can't read (use PNG, JPG, GIF or SVG). To dig deeper, turn on Settings → Avanzate → **Conserva il file .typ** and convert again.

**After I edited a template, the PDF fails.** Open **Dettagli dell'errore** (Error details): Typst names the line of `pdf.typ` with the problem. To start again from scratch, duplicate the original theme once more.

**The font isn't the one I chose.** The font must be installed on the Mac and written exactly as Font Book shows it. The warning appears under **Avvisi**.

**An image is missing.** Check the path relative to the `.md` file, or for Obsidian embeds, that **Cerca le immagini in tutto il vault** is on.

**The title appears twice.** The note starts with a `# Heading` and **Usa il nome del file come titolo** is on. Turn the setting off, or remove the heading.

**macOS asks for permission to access Documents or Desktop.** Click Allow. After rebuilding the app it may ask once more, because each build counts as a new app.

**Double-clicking a `.md` file opens another app.** Make Markdown in PDF the default: select the file in Finder, press ⌘I, choose it under **Apri con** (Open with) and click **Cambia tutto…** (Change All…).

**The preview says Pandoc is needed.** In Terminal: `brew install pandoc`.

**"Converti in PDF" doesn't show under Services.** Turn it on in System Settings → Keyboard → Keyboard Shortcuts → Services. If it still doesn't appear, log out and back in.
