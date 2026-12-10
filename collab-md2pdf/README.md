# md2pdf — Markdown to PDF in the COLLAB style

Turns a Markdown file into an A4 PDF, ready to print or send. The result has:

- a cover page with a table of contents;
- section numbers in amber;
- coloured boxes;
- code highlighted like in Visual Studio Code;
- numbered figures;
- a navy and amber bar with the page number at the bottom of every page.

See `esempio/esempio.pdf`: it is built from `esempio/esempio.md`, which shows everything you can do.

Inside the Markdown in PDF app this theme is used automatically when you choose "COLLAB". The instructions below are for running it on its own.

## Installation (once)

You need Python 3.9 or later.

```bash
pip install -r requirements.txt
python -m playwright install chromium
```

The second command downloads Chromium, about 150 MB, which is only used to print to PDF. On Windows, if `python` doesn't exist, use `py`.

## Usage

```bash
python md2pdf.py document.md                # writes document.pdf next to the file
python md2pdf.py document.md -o final.pdf   # with another name
python md2pdf.py chapter1.md chapter2.md    # several files at once
python md2pdf.py document.md --html         # also saves the HTML, to check it
python md2pdf.py document.md --css my.css   # uses my.css instead of collab/style.css
```

On Windows you can also drag one or more `.md` files onto `crea_pdf.bat`.

## What to write

Ordinary Markdown works:

- headings, bold and italics;
- lists, also nested with 2 or 4 spaces;
- tables, links and quotes;
- footnotes (`[^1]`);
- task lists (`- [ ]`);
- images, with paths relative to the `.md` file. An image alone on a line, with a caption, becomes a numbered figure: `![Caption](images/diagram.png)`.

### Frontmatter (optional)

At the top of the file, between two `---` lines:

```yaml
---
title: Document title
subtitle: One line that says what it is about
author: First Last
date: October 2026
org: COLLAB — Collaborative Development Group
org_sub: First line under the organisation | Second line
kicker: Handout
numbers: true
---
```

| Key | Effect |
|---|---|
| `title`, `subtitle` | Title and subtitle. Without `title`, the first `# Heading` in the text is used, and an italic paragraph right below it becomes the subtitle. |
| `author`, `date` | On the cover. Without `date`, the current month is used. |
| `org`, `org_sub` | Organisation in the navy block of the cover. In `org_sub`, lines are separated by a vertical bar. Without `org`, the block shows only author and date. |
| `kicker` | Small uppercase text above the title. |
| `numbers: true` | Numbers the sections (1, 2, 3; subsections 1.1, 1.2). You can also write the numbers by hand: `## 2.1 Title`. |
| `toc: false` | Cover without a table of contents. |
| `cover: false` | No cover: the title goes at the top of the first page. |
| `lang: en` | Labels in English (Note, Tip, Listing, Figure…). The default is Italian. |

The keys can also be written in Italian: `titolo`, `sottotitolo`, `autore`, `data`, `ente`, `copertina`, `indice`, `numeri`, `lingua`.

Heading levels adapt by themselves: the highest level used in the text, whether `#` or `##`, becomes the main section.

### Boxes

```markdown
:::note Optional title
Box text. Anything works inside: lists, code, tables.
:::
```

| Type | Use | Colour |
|---|---|---|
| `note` | Useful information that can be skipped | light blue |
| `tip` | Suggestions | amber |
| `warning` | Mistakes to avoid | red |
| `important` | Not to be missed | purple |
| `deepdive` | Further reading | light blue with a teal bar |
| `exercise` | Exercises: `:::exercise Exercise 2 — Title` | navy header |
| `mission` | Goals, highlighted introductions | navy |

GitHub alerts also work (`> [!NOTE]`, `> [!TIP]`, `> [!WARNING]`, `> [!IMPORTANT]`, `> [!CAUTION]`), so the same file reads well on GitHub too.

### Code

````markdown
```python                          highlighted code (python, js, c, cpp, java, json, sql, yaml, ...)
```python {title="main.py"}        numbered listing with a title
```bash                            commands: dark "Terminal" box
```bash {terminal="Terminal 2"}    with a name
```text {output}                   what a command prints: grey box
```text                            neutral preformatted text
````

## Folder contents

```text
md2pdf.py          the program
crea_pdf.bat       for Windows: drag .md files onto it
requirements.txt   Python libraries
collab/            style (style.css), code colours (syntax.py), fonts
esempio/           esempio.md, its image and esempio.pdf
```

The fonts are Outfit, Manrope and JetBrains Mono, all under the SIL Open Font License (texts in `collab/fonts/`). The colours come from the COLLAB design system (Department of Computer Science, University of Bari Aldo Moro): navy `#143d59`, amber `#f4b41c`.
