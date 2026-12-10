"""Syntax highlighting with Visual Studio Code colours (Light+ for files and outputs, Dark+ for terminals).

highlight(lang, body) returns HTML with <span class="t-…"> tokens. The colours live in handout.css:
  t-kw   keyword / language constant / self   t-ctl  control flow (import, if, return…)
  t-fn   function name or call                t-ty   class, type, module
  t-var  variable, parameter, attribute       t-const ALL_CAPS constant
  t-str  string                               t-esc  escape sequence
  t-num  number                               t-com  comment
  t-tag  XML tag / YAML key                   t-attr XML attribute
  t-val  XML attribute value / YAML scalar    t-cmd  shell command
  t-flag shell option                         t-ph   <placeholder>
  t-lvl-info / t-lvl-warn / t-lvl-err          log levels in outputs
Languages: python, xml, cmake, bash, powershell, msg (ROS interface definitions), yaml, log, text;
any other language known to Pygments (c, cpp, java, javascript, json, sql, …) through _generic().
"""
import html
import re

from pygments.lexers import get_lexer_by_name
from pygments.token import Token


def span(cls, text):
    text = html.escape(text)
    return f'<span class="t-{cls}">{text}</span>' if cls else text


# --------------------------------------------------------------------------- python
PY_CTL = {'import', 'from', 'as', 'return', 'if', 'elif', 'else', 'for', 'while', 'try', 'except',
          'finally', 'raise', 'with', 'pass', 'break', 'continue', 'yield', 'await', 'assert'}
PY_TYPES = {'int', 'float', 'str', 'bool', 'list', 'dict', 'set', 'tuple', 'bytes', 'object', 'type'}


def _python(body):
    toks = [(t, v) for t, v in get_lexer_by_name('python').get_tokens(body)]
    if toks and toks[-1][1] == '\n' and not body.endswith('\n'):
        toks = toks[:-1]
    modules = set()
    out = []
    for i, (t, v) in enumerate(toks):
        nxt = ''
        for t2, v2 in toks[i + 1:]:
            if v2.strip():
                nxt = v2
                break
        prev = ''
        for t2, v2 in reversed(toks[:i]):
            if v2.strip():
                prev = v2
                break
        cls = ''
        if t in Token.Comment:
            cls = 'com'
        elif t in Token.Literal.String.Affix:
            cls = 'kw'
        elif t in Token.Literal.String.Interpol:
            cls = 'kw'
        elif t in Token.Literal.String.Escape:
            cls = 'esc'
        elif t in Token.Literal.String:
            cls = 'str'
        elif t in Token.Literal.Number:
            cls = 'num'
        elif t in Token.Keyword.Namespace:
            cls = 'ctl'
        elif t in Token.Keyword.Constant:
            cls = 'kw'
        elif t in Token.Keyword:
            cls = 'ctl' if v in PY_CTL else 'kw'
        elif t in Token.Operator.Word:
            cls = 'kw'
        elif t in Token.Name.Namespace:
            cls = 'ty'
            if prev == 'import':
                modules.add(v.split('.')[0])
        elif t in Token.Name.Class:
            cls = 'ty'
        elif t in Token.Name.Function or t in Token.Name.Decorator:
            cls = 'fn'
        elif t in Token.Name.Builtin.Pseudo:
            cls = 'kw'
        elif t in Token.Name.Builtin:
            cls = 'ty' if v in PY_TYPES else 'fn'
        elif t in Token.Name:
            if v in modules and nxt == '.':
                cls = 'ty'
            elif v[:1].isupper() and not v.isupper():
                cls = 'ty'
            elif nxt == '(':
                cls = 'fn'
            elif v.isupper() and len(v) > 1:
                cls = 'const'
            else:
                cls = 'var'
        out.append(span(cls, v))
    return ''.join(out)


# --------------------------------------------------------------------------- xml
def _xml(body):
    out = []
    for t, v in get_lexer_by_name('xml').get_tokens(body):
        if t in Token.Comment.Preproc:
            out.append(span('tag', v))
        elif t in Token.Comment:
            out.append(span('com', v))
        elif t in Token.Name.Tag:
            out.append(span('tag', v))
        elif t in Token.Name.Attribute:
            if v.endswith('='):
                out.append(span('attr', v[:-1]) + '=')
            else:
                out.append(span('attr', v))
        elif t in Token.Literal.String:
            out.append(span('val', v))
        else:
            out.append(html.escape(v))
    res = ''.join(out)
    return res[:-1] if res.endswith('\n') and not body.endswith('\n') else res


# --------------------------------------------------------------------------- cmake
CMAKE_CTL = {'if', 'elseif', 'else', 'endif', 'foreach', 'endforeach', 'while', 'endwhile',
             'function', 'endfunction', 'macro', 'endmacro', 'return'}


def _cmake(body):
    out = []
    for t, v in get_lexer_by_name('cmake').get_tokens(body):
        if t in Token.Comment:
            out.append(span('com', v))
        elif t in Token.Name.Builtin:
            out.append(span('ctl' if v.lower() in CMAKE_CTL else 'fn', v))
        elif t in Token.Name.Variable:
            out.append(span('var', v))
        elif t in Token.Operator and v in ('${', '}'):
            out.append(span('kw', v))
        elif t in Token.Literal.String.Double:
            out.append(span('str', v))
        elif t in Token.Literal.String:
            out.append(span('kw', v) if re.fullmatch(r'[A-Z][A-Z0-9_]*', v) else html.escape(v))
        else:
            out.append(html.escape(v))
    res = ''.join(out)
    return res[:-1] if res.endswith('\n') and not body.endswith('\n') else res


# --------------------------------------------------------------------------- shell (bash, powershell)
SHELL_WORD = re.compile(r'''("(?:[^"\\]|\\.)*"?|'[^']*'?|<[A-Za-z_][\w.-]*>|\S+)''')


def _with_placeholders(w):
    parts = re.split(r'(<[A-Za-z_][\w.-]*>)', w)
    return ''.join(span('ph', p) if p.startswith('<') and p.endswith('>') else html.escape(p)
                   for p in parts)


def _shell_line(line, first_is_cmd):
    out = []
    pos = 0
    expect_cmd = first_is_cmd
    for m in SHELL_WORD.finditer(line):
        out.append(html.escape(line[pos:m.start()]))
        w = m.group(0)
        pos = m.end()
        if w.startswith('#'):
            out.append(span('com', line[m.start():]))
            pos = len(line)
            break
        if w in ('|', '&&', '||', ';', '>', '>>', '<', '2>', '&'):
            out.append(span('', w))
            expect_cmd = w in ('|', '&&', '||', ';')
            continue
        if w == '\\':
            out.append(span('', w))
            continue
        if w[0] in '"\'':
            out.append(span('str', w))
        elif re.fullmatch(r'<[A-Za-z_][\w.-]*>', w):
            out.append(span('ph', w))
        elif expect_cmd and re.match(r'(\$env:)?[A-Za-z_]\w*=', w):
            name, _, val = w.partition('=')
            out.append(span('flag', name) + '=' + span('str' if val[:1] in '"\'' else '', val))
            continue
        elif expect_cmd and re.match(r'[A-Za-z_.~/$]', w):
            out.append(span('cmd', w))
            expect_cmd = w == 'sudo'
            continue
        elif w.startswith('-'):
            out.append(span('flag', w))
        elif w.startswith('$'):
            out.append(span('flag', w))
        elif re.fullmatch(r'\d+(\.\d+)?', w):
            out.append(span('num', w))
        else:
            # words with an embedded string: KEY="value", TURTLEBOT3_MODEL=waffle_pi
            mm = re.match(r'([A-Za-z_][\w]*=)(.*)', w)
            if mm and expect_cmd:
                out.append(span('flag', mm.group(1)) + span('str' if mm.group(2)[:1] in '"\'' else '',
                                                           mm.group(2)))
                continue
            out.append(_with_placeholders(w))
        expect_cmd = False
    out.append(html.escape(line[pos:]))
    return ''.join(out)


def _shell(body):
    lines = body.split('\n')
    out = []
    cont = False
    for line in lines:
        out.append(_shell_line(line, not cont))
        cont = line.rstrip().endswith('\\')
    return '\n'.join(out)


# --------------------------------------------------------------------------- ROS interfaces (.msg)
MSG_BASIC = re.compile(r'(bool|byte|char|float32|float64|u?int(8|16|32|64)|w?string)(<=\d+)?(\[(<=)?\d*\])?$')
MSG_LINE = re.compile(r'^(\s*)([A-Za-z][\w/]*(?:<=\d+)?(?:\[(?:<=)?\d*\])?)(\s+)([A-Za-z_]\w*)(.*)$')


def _msg_line(line):
    code, hash_, comment = line.partition('#')
    m = MSG_LINE.match(code)
    out = ''
    if m:
        indent, typ, sp, name, rest = m.groups()
        cls = 'kw' if MSG_BASIC.match(typ) else 'ty'
        out = html.escape(indent) + span(cls, typ) + sp + span('const' if name.isupper() else 'var', name)
        mm = re.match(r'(\s*=?\s*)(\S+)?(.*)$', rest)
        if mm and mm.group(2):
            out += html.escape(mm.group(1)) + span('num', mm.group(2)) + html.escape(mm.group(3))
        else:
            out += html.escape(rest)
    else:
        out = html.escape(code)
    if hash_:
        out += span('com', hash_ + comment)
    return out


def _msg(body):
    return '\n'.join(_msg_line(line) for line in body.split('\n'))


# --------------------------------------------------------------------------- yaml-like echo output
YAML_KEY = re.compile(r'^(\s*(?:- )?"?)([A-Za-z_][\w.]*)(:)(\s*)(.*)$')
NUM = re.compile(r'^-?(\d+(\.\d*)?([eE][-+]?\d+)?|\.inf|-\.inf|\.nan|inf|nan)$')


def _yaml_value(v):
    if not v:
        return ''
    if NUM.match(v):
        return span('num', v)
    if v[0] in '\'"':
        return span('str', v)
    return span('val', v)


def _yaml(body):
    out = []
    for line in body.split('\n'):
        m = YAML_KEY.match(line)
        if m:
            ind, key, colon, sp, val = m.groups()
            out.append(html.escape(ind) + span('tag', key) + colon + sp + _yaml_value(val))
            continue
        m = re.match(r'^(\s*- )(.*)$', line)
        if m:
            out.append(html.escape(m.group(1)) + _yaml_value(m.group(2)))
            continue
        out.append(html.escape(line))
    return '\n'.join(out)


def looks_like_yaml(body):
    lines = [ln for ln in body.split('\n') if ln.strip() and ln.strip() != '...']
    if not lines:
        return False
    ok = sum(1 for ln in lines if YAML_KEY.match(ln) or re.match(r'^\s*- ', ln) or ln.strip() == '---')
    return ok / len(lines) >= 0.8


# --------------------------------------------------------------------------- ROS log output
LEVEL = re.compile(r'\[(INFO|WARN|ERROR|FATAL|DEBUG)\]')


def _log(body):
    out = []
    pos = 0
    for m in LEVEL.finditer(body):
        out.append(html.escape(body[pos:m.start()]))
        lvl = m.group(1)
        cls = {'INFO': 'lvl-info', 'WARN': 'lvl-warn', 'ERROR': 'lvl-err', 'FATAL': 'lvl-err'}.get(lvl, '')
        out.append(span(cls, m.group(0)))
        pos = m.end()
    out.append(html.escape(body[pos:]))
    return ''.join(out)


def highlight(lang, body):
    if lang == 'python':
        return _python(body)
    if lang == 'xml':
        return _xml(body)
    if lang == 'cmake':
        return _cmake(body)
    if lang in ('bash', 'sh', 'shell', 'powershell'):
        return _shell(body)
    if lang == 'msg':
        return _msg(body)
    if lang == 'yaml':
        return _yaml(body)
    if lang == 'log':
        return _log(body)
    if lang in ('', 'text', 'plain', 'txt', 'output'):
        return html.escape(body)
    return _generic(lang, body)


GENERIC = [   # most specific first
    (Token.Comment, 'com'), (Token.Literal.String.Escape, 'esc'), (Token.Literal.String, 'str'),
    (Token.Literal.Number, 'num'), (Token.Keyword.Type, 'ty'), (Token.Keyword.Constant, 'kw'),
    (Token.Keyword.Namespace, 'ctl'), (Token.Keyword, 'kw'), (Token.Name.Builtin, 'fn'),
    (Token.Name.Function, 'fn'), (Token.Name.Class, 'ty'), (Token.Name.Namespace, 'ty'),
    (Token.Name.Tag, 'tag'), (Token.Name.Attribute, 'attr'), (Token.Name.Decorator, 'fn'),
    (Token.Name.Constant, 'const'), (Token.Name.Variable, 'var'), (Token.Name.Label, 'var'),
    (Token.Comment.Preproc, 'ctl'),
]
CONTROL = {'if', 'else', 'elif', 'for', 'while', 'do', 'switch', 'case', 'return', 'break', 'continue',
           'try', 'catch', 'finally', 'throw', 'import', 'from', 'export', 'include', 'goto', 'yield'}


def _generic(lang, body):
    """Any language Pygments knows, mapped onto the same VS Code colour classes."""
    try:
        lexer = get_lexer_by_name(lang)
    except Exception:
        return html.escape(body)
    toks = list(lexer.get_tokens(body))
    if toks and toks[-1][1] == '\n' and not body.endswith('\n'):
        toks = toks[:-1]
    out = []
    for i, (t, v) in enumerate(toks):
        cls = ''
        for tt, c in GENERIC:
            if t in tt:
                cls = c
                break
        if cls == 'kw' and v in CONTROL:
            cls = 'ctl'
        if not cls and t in Token.Name:
            nxt = next((w for _, w in toks[i + 1:i + 3] if w.strip()), '')
            cls = 'fn' if nxt.startswith('(') else ''
        out.append(span(cls, v))
    return ''.join(out)


def guess_output(body, include=None):
    """Pick a highlighter for a command output."""
    if include and include.endswith('_show.txt'):
        return 'msg'
    if LEVEL.search(body):
        return 'log'
    if include and include.endswith('_proto.txt'):
        return 'yaml'
    if looks_like_yaml(body):
        return 'yaml'
    return 'text'
