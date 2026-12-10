#!/usr/bin/env python3
"""Markdown -> PDF in stile COLLAB.

    python md2pdf.py documento.md                 # scrive documento.pdf accanto al file
    python md2pdf.py documento.md -o fuori.pdf    # nome scelto
    python md2pdf.py *.md                         # più file in una volta
    python md2pdf.py documento.md --html          # salva anche l'HTML (per controllare)

Markdown normale (titoli, elenchi, tabelle, link, immagini, codice, citazioni, note a piè di pagina)
più alcune estensioni facoltative, descritte nel README:
  frontmatter  ---  title / subtitle / author / date / org / ...  ---
  box          :::note | tip | warning | important | deepdive | exercise | mission  Titolo ... :::
               oppure gli avvisi di GitHub: > [!NOTE]  > [!TIP]  > [!WARNING]  > [!IMPORTANT]  > [!CAUTION]
  codice       ```python {title="file.py"}   ```bash {terminal="Terminale 1"}   ```text {output}   ```text {plain}
"""
import argparse
import datetime
import html
import os
import pathlib
import re
import sys
import urllib.parse

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HERE, 'collab')
sys.path.insert(0, ASSETS)

try:
    import markdown
    import syntax
except ImportError as e:
    sys.exit(f'Manca una libreria Python ({e.name}). Esegui: pip install -r requirements.txt')

LABELS = {
    'it': {'note': 'Nota', 'tip': 'Suggerimento', 'warning': 'Attenzione', 'important': 'Importante',
           'caution': 'Cautela', 'deepdive': 'Approfondimento', 'exercise': 'Esercizio', 'mission': 'Missione',
           'output': 'Output', 'listing': 'Listato', 'figure': 'Figura', 'terminal': 'Terminale',
           'contents': 'In questo documento',
           'months': ['gennaio', 'febbraio', 'marzo', 'aprile', 'maggio', 'giugno', 'luglio', 'agosto',
                      'settembre', 'ottobre', 'novembre', 'dicembre']},
    'en': {'note': 'Note', 'tip': 'Tip', 'warning': 'Warning', 'important': 'Important',
           'caution': 'Caution', 'deepdive': 'Deep dive', 'exercise': 'Exercise', 'mission': 'Mission',
           'output': 'Output', 'listing': 'Listing', 'figure': 'Figure', 'terminal': 'Terminal',
           'contents': 'In this document',
           'months': ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August',
                      'September', 'October', 'November', 'December']},
}
# Italian names for the frontmatter keys
ALIASES = {'titolo': 'title', 'sottotitolo': 'subtitle', 'autore': 'author', 'autori': 'author',
           'data': 'date', 'ente': 'org', 'organizzazione': 'org', 'sottoente': 'org_sub',
           'occhiello': 'kicker', 'copertina': 'cover', 'indice': 'toc', 'numeri': 'numbers',
           'lingua': 'lang'}
SHELLS = {'bash', 'sh', 'shell', 'zsh', 'console', 'powershell', 'ps1', 'cmd', 'bat'}
BOX_KINDS = {'note', 'tip', 'warning', 'important', 'caution', 'deepdive', 'exercise', 'mission'}


# ----------------------------------------------------------------------------- parsing
def parse_front(text):
    meta = {}
    m = re.match(r'^﻿?---\s*\n(.*?)\n---\s*\n', text, re.S)
    if not m:
        return meta, text
    for line in m.group(1).splitlines():
        if ':' not in line or line.lstrip().startswith('#'):
            continue
        k, v = line.split(':', 1)
        k = k.strip().lower()
        v = v.strip()
        if len(v) >= 2 and v[0] == v[-1] and v[0] in '"\'':
            v = v[1:-1]
        meta[ALIASES.get(k, k)] = v
    return meta, text[m.end():]


def truthy(v, default=True):
    if v is None:
        return default
    return str(v).strip().lower() not in ('false', 'no', 'off', '0', 'falso')


def parse_attrs(s):
    attrs = {}
    for m in re.finditer(r'(\w+)(?:="([^"]*)")?', (s or '').strip().strip('{}')):
        attrs[m.group(1)] = m.group(2) if m.group(2) is not None else True
    return attrs


def github_alerts(text):
    """> [!NOTE] ... blocks become :::note boxes."""
    out, lines, i = [], text.split('\n'), 0
    while i < len(lines):
        m = re.match(r'^>\s*\[!(NOTE|TIP|WARNING|IMPORTANT|CAUTION)\]\s*(.*)$', lines[i], re.I)
        if m:
            out.append(f':::{m.group(1).lower()} {m.group(2).strip()}'.rstrip())
            i += 1
            while i < len(lines) and lines[i].startswith('>'):
                out.append(re.sub(r'^>\s?', '', lines[i]))
                i += 1
            out.append(':::')
            continue
        out.append(lines[i])
        i += 1
    return '\n'.join(out)


ITEM = re.compile(r'^( *)([-*+]|\d+[.)])( +)(.*)$')


def normalize_lists(text):
    """Python-Markdown wants 4 spaces per nesting level; people write 2 or 3. Re-indent list items
    and their continuation lines by nesting depth. A fenced block inside a list item becomes an
    indented code block there (fences at the left margin are handled by md2pdf itself)."""
    out, stack = [], []
    fence = None          # (fence chars, original indent, new indent) while inside a fence in a list
    lines = text.split('\n')
    top_fence = None
    for line in lines:
        f = re.match(r'^( *)(```+|~~~+)', line)
        if top_fence:                                   # fence at the left margin: copy verbatim
            out.append(line)
            if f and not f.group(1) and f.group(2)[0] == top_fence:
                top_fence = None
            continue
        if fence:
            if f and f.group(2)[0] == fence[0][0]:
                fence = None
                out.append('')
                continue
            body = line[min(fence[1], len(line) - len(line.lstrip(' '))):]
            out.append(' ' * fence[2] + body if body.strip() else '')
            continue
        if f and stack and f.group(1):
            fence = (f.group(2), len(f.group(1)), 4 * len(stack) + 4)
            out.append('')
            continue
        if f and not f.group(1):
            stack = []
            top_fence = f.group(2)[0]
            out.append(line)
            continue
        m = ITEM.match(line)
        if m:
            ind = len(m.group(1))
            while stack and ind < stack[-1]:
                stack.pop()
            if not stack or ind > stack[-1]:
                stack.append(ind)
            out.append('    ' * (len(stack) - 1) + m.group(2) + ' ' + m.group(4))
        elif not line.strip():
            out.append(line)
        elif line.startswith(' ') and stack:
            out.append('    ' * len(stack) + line.lstrip())
        else:
            stack = []
            out.append(line)
    return '\n'.join(out)


def footnotes(text):
    """[^id] references and '[^id]: text' definitions, numbered across the whole document."""
    defs = {}

    def grab(m):
        defs[m.group(1)] = m.group(2).strip()
        return ''
    text = re.sub(r'^\[\^([^\]]+)\]:\s*(.+)$', grab, text, flags=re.M)
    order = []

    def ref(m):
        k = m.group(1)
        if k not in defs:
            return m.group(0)
        if k not in order:
            order.append(k)
        n = order.index(k) + 1
        return f'<sup class="fnref"><a href="#fn{n}" id="fnref{n}">{n}</a></sup>'
    text = re.sub(r'\[\^([^\]]+)\](?!:)', ref, text)
    return text, [(i + 1, defs[k]) for i, k in enumerate(order)]


def parse(text):
    """Tree nodes: ('md', str) ('code', lang, attrs, body) ('img', src, caption) ('box', kind, title, children)."""
    lines = text.split('\n')
    root, stack, buf = [], [], []
    stack.append(root)

    def flush():
        t = '\n'.join(buf).strip('\n')
        if t.strip():
            stack[-1].append(('md', t))
        buf.clear()
    i = 0
    while i < len(lines):
        line = lines[i]
        m = re.match(r'^(```+|~~~+)\s*([\w+#.-]*)\s*(\{.*\})?\s*$', line)
        if m:
            flush()
            fence = m.group(1)
            body = []
            i += 1
            while i < len(lines) and not re.match(r'^' + re.escape(fence[0]) + '{' + str(len(fence)) + r',}\s*$', lines[i]):
                body.append(lines[i])
                i += 1
            stack[-1].append(('code', (m.group(2) or 'text').lower(), parse_attrs(m.group(3)), '\n'.join(body)))
            i += 1
            continue
        m = re.match(r'^:::\s*(\w+)\s*(.*)$', line)
        if m and m.group(1).lower() in BOX_KINDS:
            flush()
            node = ('box', m.group(1).lower(), m.group(2).strip(), [])
            stack[-1].append(node)
            stack.append(node[3])
            i += 1
            continue
        if re.match(r'^:::\s*$', line) and len(stack) > 1:
            flush()
            stack.pop()
            i += 1
            continue
        m = re.match(r'^!\[([^\]]*)\]\(\s*<?([^)\s>]+)>?(?:\s+"[^"]*")?\s*\)\s*$', line)
        if m:
            flush()
            stack[-1].append(('img', m.group(2), m.group(1)))
            i += 1
            continue
        buf.append(line)
        i += 1
    flush()
    return root


def walk(tree):
    for n in tree:
        yield n
        if n[0] == 'box':
            yield from walk(n[3])


# ----------------------------------------------------------------------------- headings
HEAD = re.compile(r'^(#{1,6})\s+(.+?)\s*#*\s*$', re.M)


def take_title(tree, meta):
    """Without a title in the frontmatter, the first '# heading' becomes the title."""
    if meta.get('title'):
        return
    for idx, n in enumerate(tree):
        if n[0] != 'md':
            continue
        m = HEAD.search(n[1])
        if m and m.group(1) == '#':
            meta['title'] = m.group(2)
            rest = (n[1][:m.start()] + n[1][m.end():]).strip('\n')
            # a paragraph in italics right after the title becomes the subtitle
            s = re.match(r'^\s*[*_]([^*_\n].*?)[*_]\s*(\n\n|$)', rest)
            if s and not meta.get('subtitle'):
                meta['subtitle'] = s.group(1)
                rest = rest[s.end():]
            tree[idx] = ('md', rest)
        return


def shift_headings(tree):
    """The highest heading level left in the text is drawn as a section (h2)."""
    levels = [len(m.group(1)) for n in walk(tree) if n[0] == 'md' for m in HEAD.finditer(n[1])]
    if not levels:
        return
    delta = 2 - min(levels)
    if delta == 0:
        return

    def fix(t):
        return HEAD.sub(lambda m: '#' * max(1, min(6, len(m.group(1)) + delta)) + ' ' + m.group(2), t)

    def rec(nodes):
        for k, n in enumerate(nodes):
            if n[0] == 'md':
                nodes[k] = ('md', fix(n[1]))
            elif n[0] == 'box':
                rec(n[3])
    rec(tree)


def number_sections(tree):
    """numbers: true -> '## Title' becomes '## 1 Title', '### Sub' becomes '### 1.1 Sub'."""
    sec = [0, 0]

    def fix(t):
        def rep(m):
            if len(m.group(1)) == 2:
                sec[0] += 1
                sec[1] = 0
                return f'## {sec[0]} {m.group(2)}'
            if len(m.group(1)) == 3 and sec[0]:
                sec[1] += 1
                return f'### {sec[0]}.{sec[1]} {m.group(2)}'
            return m.group(0)
        return HEAD.sub(rep, t)
    for k, n in enumerate(tree):
        if n[0] == 'md':
            tree[k] = ('md', fix(n[1]))


# ----------------------------------------------------------------------------- HTML
MD = markdown.Markdown(extensions=['tables', 'sane_lists', 'fenced_code', 'attr_list', 'md_in_html'])


def md_html(text):
    MD.reset()
    out = MD.convert(text)
    out = out.replace('<table>', '<div class="table-wrap"><table>').replace('</table>', '</table></div>')
    out = re.sub(r'<p><strong>([^<]*)</strong></p>', r'<p class="lead"><strong>\1</strong></p>', out)
    # task lists: - [ ] and - [x]
    out = re.sub(r'<li>\[( |x|X)\]\s*', lambda m: '<li class="task"><input type="checkbox"%s> '
                 % (' checked' if m.group(1).lower() == 'x' else ''), out)
    out = re.sub(r'<li>(<p>)\[( |x|X)\]\s*', lambda m: '<li class="task">%s<input type="checkbox"%s> '
                 % (m.group(1), ' checked' if m.group(2).lower() == 'x' else ''), out)
    # numbered sections: <h2>1.2 Title</h2> -> amber number pill
    out = re.sub(r'<h2>(\d+(?:\.\d+)*\.?)\s+(.*?)</h2>', r'<h2><span class="secnum">\1</span>\2</h2>', out)
    return out


def inline_md(text):
    MD.reset()
    return re.sub(r'^<p>(.*)</p>$', r'\1', MD.convert(text).strip(), flags=re.S)


class Doc:
    def __init__(self, path, meta, lang):
        self.dir = os.path.dirname(os.path.abspath(path))
        self.meta = meta
        self.L = LABELS[lang]
        self.listing = 0
        self.figure = 0

    def url(self, src):
        if re.match(r'^[a-z]+://', src) or src.startswith('data:'):
            return src
        return pathlib.Path(os.path.join(self.dir, urllib.parse.unquote(src))).resolve().as_uri()

    def code(self, lang, attrs, body):
        body = body.replace('\t', '    ')
        L = self.L
        if 'terminal' in attrs or (lang in SHELLS and not ({'output', 'plain', 'title', 'snippet'} & set(attrs))):
            label = attrs['terminal'] if isinstance(attrs.get('terminal'), str) else L['terminal']
            label = re.sub(r'^Terminal\b', L['terminal'], label)
            sh = 'powershell' if lang in ('powershell', 'ps1') else 'bash'
            return (f'<figure class="blk terminal"><figcaption><span class="ov">{html.escape(label)}</span>'
                    f'</figcaption><pre><code class="hl">{syntax.highlight(sh, body)}</code></pre></figure>')
        if 'output' in attrs or lang == 'output':
            kind = syntax.guess_output(body)
            return (f'<figure class="blk output"><figcaption><span class="ov">{L["output"]}</span></figcaption>'
                    f'<pre><code class="hl">{syntax.highlight(kind, body)}</code></pre></figure>')
        if 'plain' in attrs or lang in ('text', 'txt', 'plain', 'plaintext'):
            return f'<figure class="blk plain"><pre><code>{html.escape(body)}</code></pre></figure>'
        if 'title' in attrs:
            self.listing += 1
            return (f'<figure class="blk listing"><figcaption><span class="ov">{L["listing"]} {self.listing}</span>'
                    f'<span class="ttl">{inline_md(attrs["title"])}</span></figcaption>'
                    f'<pre><code class="hl">{syntax.highlight(lang, body)}</code></pre></figure>')
        return f'<figure class="blk snippet"><pre><code class="hl">{syntax.highlight(lang, body)}</code></pre></figure>'

    def image(self, src, cap):
        svg = ' svg' if src.lower().split('?')[0].endswith('.svg') else ''
        inner = f'<img src="{html.escape(self.url(src))}" alt="{html.escape(cap)}">'
        if not cap:
            return f'<figure class="fig image{svg}">{inner}</figure>'
        self.figure += 1
        return (f'<figure class="fig image{svg}">{inner}<figcaption><span class="ov">{self.L["figure"]} '
                f'{self.figure}</span> {inline_md(cap)}</figcaption></figure>')

    def box(self, kind, title, children):
        inner = self.tree(children)
        label = self.L.get(kind, kind)
        if kind == 'exercise':
            m = re.match(r'^((?:Esercizio|Exercise)\s+[\w.]+)\s*[—–:-]\s*(.*)$', title)
            ov, t = (m.group(1), m.group(2)) if m else (label, title)
            return (f'<section class="box exercise"><div class="ex-head"><span class="ov">{html.escape(ov)}</span>'
                    f'<span class="ex-title">{inline_md(t)}</span></div><div class="box-body">{inner}</div></section>')
        if kind == 'mission':
            t = re.sub(r'^(Missione|Mission)\s*[—–:-]\s*', '', title)
            tt = f'<div class="box-title">{inline_md(t)}</div>' if t else ''
            return f'<section class="box mission"><span class="ov">{label}</span>{tt}{inner}</section>'
        tt = f'<div class="box-title">{inline_md(title)}</div>' if title else ''
        return f'<aside class="box {kind}"><span class="ov">{label}</span>{tt}{inner}</aside>'

    def tree(self, nodes):
        out = []
        for n in nodes:
            if n[0] == 'md':
                out.append(md_html(n[1]))
            elif n[0] == 'code':
                out.append(self.code(n[1], n[2], n[3]))
            elif n[0] == 'img':
                out.append(self.image(n[1], n[2]))
            elif n[0] == 'box':
                out.append(self.box(n[1], n[2], n[3]))
        return '\n'.join(out)


def sections(tree):
    out = []
    for n in tree:
        if n[0] == 'md':
            out += [m.group(1) for m in re.finditer(r'^## (.+)$', n[1], re.M)]
    return out


def cover(meta, tree, L):
    if not truthy(meta.get('cover')):
        who = [x for x in (meta.get('author'), meta.get('date')) if x]
        sub = f'<p class="subtitle">{inline_md(meta["subtitle"])}</p>' if meta.get('subtitle') else ''
        kicker = f'<div class="ov kicker">{inline_md(meta["kicker"])}</div>' if meta.get('kicker') else ''
        return (f'<header class="doc-head">{kicker}<h1>{inline_md(meta.get("title", ""))}</h1>{sub}'
                f'<div class="doc-meta">{" · ".join(inline_md(x) for x in who)}</div>'
                f'<div class="rail"><span class="bar"></span><span class="cap"></span></div></header>')
    items = []
    if truthy(meta.get('toc')):
        for t in sections(tree):
            m = re.match(r'(\d+(?:\.\d+)*\.?)\s+(.*)', t)
            num, txt = (m.group(1), m.group(2)) if m else ('', t)
            items.append(f'<li><span class="num">{html.escape(num)}</span>{inline_md(txt)}</li>')
    toc = ''
    if len(items) >= 2:
        toc = (f'<div class="ov contents-ov">{L["contents"]}</div><ol class="contents" '
               f'style="grid-template-rows: repeat({(len(items) + 1) // 2}, auto)">{"".join(items)}</ol>')
    kicker = f'<div class="ov kicker">{inline_md(meta["kicker"])}</div>' if meta.get('kicker') else ''
    sub = f'<p class="subtitle">{inline_md(meta["subtitle"])}</p>' if meta.get('subtitle') else ''
    who = [x for x in (meta.get('author'), meta.get('date')) if x]
    whoh = '<span class="dot">·</span>'.join(f'<span>{inline_md(x)}</span>' for x in who)
    if meta.get('org'):
        subs = ''.join(f'<div class="cb-sub">{inline_md(s.strip())}</div>'
                       for s in meta.get('org_sub', '').split('|') if s.strip())
        block = (f'<div class="cover-block"><div class="cb-lab">{inline_md(meta["org"])}</div>{subs}'
                 f'<div class="cb-meta">{whoh}</div><div class="rail rev"><span class="bar"></span>'
                 f'<span class="cap"></span></div></div>')
    else:
        block = (f'<div class="cover-block compact"><div class="cb-meta">{whoh}</div>'
                 f'<div class="rail rev"><span class="bar"></span><span class="cap"></span></div></div>')
    return (f'<section class="cover"><div class="cover-top">{kicker}<h1>{inline_md(meta.get("title", ""))}</h1>'
            f'{sub}{toc}</div>{block}</section>')


def build_html(path, lang_arg=None, css_path=None):
    with open(path, encoding='utf-8-sig') as f:
        text = f.read().replace('\r\n', '\n')
    meta, text = parse_front(text)
    lang = (lang_arg or meta.get('lang') or 'it').lower()[:2]
    lang = lang if lang in LABELS else 'it'
    L = LABELS[lang]
    if 'date' not in meta:
        today = datetime.date.today()
        meta['date'] = f'{L["months"][today.month - 1]} {today.year}'.capitalize()
    text, notes = footnotes(normalize_lists(github_alerts(text)))
    tree = parse(text)
    take_title(tree, meta)
    if not meta.get('title'):
        meta['title'] = os.path.splitext(os.path.basename(path))[0].replace('_', ' ').replace('-', ' ')
    shift_headings(tree)
    if truthy(meta.get('numbers'), default=False):
        number_sections(tree)
    doc = Doc(path, meta, lang)
    body = doc.tree(tree)
    if notes:
        body += ('<section class="footnote"><hr><ol>' + ''.join(
            f'<li id="fn{n}">{inline_md(t)}</li>' for n, t in notes) + '</ol></section>')
    with open(css_path or os.path.join(ASSETS, 'style.css'), encoding='utf-8') as f:
        css = f.read()
    with open(os.path.join(ASSETS, 'fonts.css'), encoding='utf-8') as f:
        fonts_url = pathlib.Path(ASSETS, 'fonts').resolve().as_uri() + '/'
        fonts = f.read().replace('url("fonts/', f'url("{fonts_url}')
    title = re.sub(r'<[^>]+>', '', inline_md(meta['title']))
    return (f'<!doctype html><html lang="{lang}"><head><meta charset="utf-8"><title>{html.escape(title)}</title>'
            f'<meta name="author" content="{html.escape(meta.get("author", ""))}">'
            f'<style>{fonts}\n{css}</style></head><body>{cover(meta, tree, L)}<main>{body}</main></body></html>')


# ----------------------------------------------------------------------------- PDF
MARK_LONG = '''() => {
  const pageH = 297 - 18 - 20, mm = px => px * 25.4 / 96;
  document.querySelectorAll('.blk, .box, .table-wrap').forEach(el => {
    const h = mm(el.getBoundingClientRect().height);
    const loose = el.matches('.output, .plain, .terminal, .box, .table-wrap');
    if (h > pageH * (loose ? 0.3 : 0.45)) el.classList.add('long');
  });
}'''


def to_pdf(jobs):
    try:
        from playwright.sync_api import sync_playwright
    except ImportError:
        sys.exit('Manca Playwright. Esegui: pip install -r requirements.txt  e poi  python -m playwright install chromium')
    with sync_playwright() as p:
        try:
            browser = p.chromium.launch()
        except Exception as e:
            sys.exit(f'Chromium non parte ({str(e).splitlines()[0]}).\nEsegui una volta: python -m playwright install chromium')
        page = browser.new_page()
        for html_path, pdf_path in jobs:
            uri = pathlib.Path(html_path).resolve().as_uri()
            page.goto(uri, wait_until='load')
            # load every face, including those only the page margins use (the page number)
            page.evaluate('''() => Promise.all(['400 10pt "JetBrains Mono"', '600 10pt "JetBrains Mono"',
              '400 10pt Manrope', '700 10pt Manrope', '600 10pt Outfit', '700 10pt Outfit']
              .map(f => document.fonts.load(f))).then(() => document.fonts.ready)''')
            page.evaluate(MARK_LONG)
            page.pdf(path=pdf_path, print_background=True, prefer_css_page_size=True)
            print('creato', pdf_path)
        browser.close()


def main():
    ap = argparse.ArgumentParser(description='Markdown -> PDF in stile COLLAB')
    ap.add_argument('files', nargs='+', help='uno o più file .md')
    ap.add_argument('-o', '--output', help='nome del PDF (solo con un file in ingresso)')
    ap.add_argument('--html', action='store_true', help="salva anche l'HTML accanto al PDF")
    ap.add_argument('--lang', choices=['it', 'en'], help='lingua delle etichette (default: it, o lang: nel frontmatter)')
    ap.add_argument('--css', help='foglio di stile da usare al posto di collab/style.css')
    a = ap.parse_args()
    if a.output and len(a.files) > 1:
        sys.exit('-o si può usare solo con un file')
    if a.css and not os.path.isfile(a.css):
        sys.exit(f'Foglio di stile non trovato: {a.css}')
    jobs, temps = [], []
    for f in a.files:
        if not os.path.isfile(f):
            sys.exit(f'File non trovato: {f}')
        pdf = a.output or os.path.splitext(f)[0] + '.pdf'
        h = os.path.splitext(pdf)[0] + ('.html' if a.html else '.tmp.html')
        with open(h, 'w', encoding='utf-8') as out:
            out.write(build_html(f, a.lang, a.css))
        jobs.append((h, pdf))
        if not a.html:
            temps.append(h)
    try:
        to_pdf(jobs)
    finally:
        for t in temps:
            try:
                os.remove(t)
            except OSError:
                pass


if __name__ == '__main__':
    main()
