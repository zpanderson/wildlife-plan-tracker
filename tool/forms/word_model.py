"""What a Word file says about how its blocks are laid out, and the height
rule of design 5.7 for the blocks no page of TPWD's shows (S06-17 AC3).

Two halves:

- **Formats** (read from the file): each paragraph's alignment, indents,
  spacing, tab stops and keep flags; each table row's cells (edges,
  padding, vertical alignment, borders), its table's borders and whether
  it floats; each printed piece of text with its font, size, bold and
  italic. These are facts of the file.
- **The height rule** (`layout_block`): where Word would put a block's
  lines, labels, blanks and boxes, and how tall the block is, worked out
  the way 5.7 measured Word doing it on TPWD's PDF of the PWD-885:
  - a character's advance is its Arial (or Times New Roman) width at the
    nominal size, rounded to Word's printer grid of 0.06 pt (1,200 dpi);
  - a line is 1.15 times its largest type size tall (the fonts' ascent,
    descent and line gap), with its baseline 0.222 (Arial) or 0.226 (Times
    New Roman) of the size above its bottom; a paragraph's mark counts only
    on an empty line; a picture sets its line's height;
  - a row is as tall as its stated minimum or its content, whichever is
    greater (cells merged down the rows count for none), plus its top
    border (the table's inside border where the row's cells take it, which
    Word reserves even where it draws none) and, for a table's last row,
    its bottom border;
  - text a negative indent puts left of its cell is not printed;
  - a check box is two en spaces of 8 pt type with a 0.48 pt line round
    them: 9.84 pt wide and 10.14 pt tall, its bottom 2.3 pt below the
    baseline; a blank is five en spaces of its own type.

measure_pwd888.py checks the rule against every block TPWD's PDF of the
PWD-885 shows (its report gives how far apart they are), and uses it only
for the blocks of the PWD-888 that the PDF doesn't show, which it marks
`computed`.
"""

import struct

from pdfminer.fontmetrics import FONT_METRICS

GRID = 0.06  # Word's printer grid: 1,200 dpi
BOX_LINE = 0.48
BOX_HEIGHT = 10.14
BOX_BOTTOM_BELOW_BASELINE = 2.3

# Line metrics: a line's height is the fonts' winAscent, winDescent and line
# gap (units of 2,048 to the em), as Word sets single spacing; the baseline
# is 0.222 of the size above the line's bottom, as TPWD's PDF of the PWD-885
# shows it (a shaded heading's band is the line's box: 79.20 to 91.86 with
# its baseline at 89.46, for 11 pt Arial).
_LINE = {
    'Arial': ((1854 + 434 + 67) / 2048 - 0.222, (1854 + 434 + 67) / 2048),
    'Times New Roman': ((1825 + 443 + 87) / 2048 - 0.226,
                        (1825 + 443 + 87) / 2048),
}

# Arial's and Times New Roman's widths: the PDF standard fonts' metrics
# that pdfminer.six ships (Helvetica's widths are Arial's, Times's are Times
# New Roman's, for the characters the form prints).
_METRICS = {
    ('Arial', False, False): FONT_METRICS['Helvetica'][1],
    ('Arial', True, False): FONT_METRICS['Helvetica-Bold'][1],
    ('Arial', False, True): FONT_METRICS['Helvetica-Oblique'][1],
    ('Arial', True, True): FONT_METRICS['Helvetica-BoldOblique'][1],
    ('Times New Roman', False, False): FONT_METRICS['Times-Roman'][1],
    ('Times New Roman', True, False): FONT_METRICS['Times-Bold'][1],
    ('Times New Roman', False, True): FONT_METRICS['Times-Italic'][1],
    ('Times New Roman', True, True): FONT_METRICS['Times-BoldItalic'][1],
}
# Characters the standard metrics name differently, or lack: the en space
# (U+2002) is Arial's figure width and Times's half em.
_EXTRA = {'Arial': {'\u2002': 556}, 'Times New Roman': {'\u2002': 500}}


def font_family(name):
    return 'Times New Roman' if name and 'Times' in name else 'Arial'


def char_width(ch, font, bold, italic, size):
    """The advance Word gives a character: its width at the nominal size,
    rounded to the printer grid."""
    fam = font_family(font)
    w = _EXTRA[fam].get(ch)
    if w is None:
        w = _METRICS[(fam, bool(bold), bool(italic))].get(ch)
    if w is None:
        w = _METRICS[(fam, bool(bold), bool(italic))].get(' ')
    return round(w * size / 1000 / GRID) * GRID


def text_width(text, font, bold, italic, size):
    return sum(char_width(c, font, bold, italic, size) for c in text)


def line_metrics(font, size):
    """(ascent to the baseline, height) of a line of this type."""
    asc, height = _LINE[font_family(font)]
    return asc * size, height * size


def face_name(bold, italic):
    if bold and italic:
        return 'boldItalic'
    if bold:
        return 'bold'
    if italic:
        return 'italic'
    return 'regular'


# ---------------------------------------------------------------------------
# Paragraph formats


def _i16(a):
    return struct.unpack('<h', a[:2])[0]


def _u16(a):
    return struct.unpack('<H', a[:2])[0]


def _tabs(doc, para):
    """Tab stops (positions in points from the paragraph's origin, with
    their alignment), applying the style chain's and the paragraph's own
    tab changes in order."""
    stops = {}

    def apply(op, a):
        if op not in (0xC60D, 0xC615):
            return
        p = 0
        ndel = a[p]
        p += 1
        dels = [_i16(a[p + 2 * k:p + 2 * k + 2]) for k in range(ndel)]
        p += 2 * ndel
        if op == 0xC615:  # sprmPChgTabs: deletions carry a close distance
            p += 2 * ndel
        nadd = a[p]
        p += 1
        adds = [_i16(a[p + 2 * k:p + 2 * k + 2]) for k in range(nadd)]
        p += 2 * nadd
        tbds = a[p:p + nadd]
        for d in dels:
            stops.pop(d, None)
        for k, pos in enumerate(adds):
            jc = tbds[k] & 7 if k < len(tbds) else 0
            stops[pos] = ('left', 'center', 'right', 'decimal', 'bar',
                          'left', 'left', 'left')[jc]

    for s in doc._style_chain(para['istd']):
        for op, a in s['papx']:
            apply(op, a)
    for op, a in para['sprms']:
        apply(op, a)
    return sorted((pos / 20, jc) for pos, jc in stops.items()
                  if jc != 'bar')


def para_format(doc, para):
    pr = para['props']

    def tw(ops, default=0):
        for op in ops:
            if op in pr:
                return _i16(pr[op]) / 20
        return default

    jc = pr.get(0x2461, pr.get(0x2403))
    align = ('left', 'center', 'right', 'justify')[jc[0] & 3] if jc else \
        'left'
    line = pr.get(0x6412)
    spacing = None
    if line:
        dya, mult = _i16(line[0:2]), _i16(line[2:4])
        if mult:
            spacing = ('multiple', dya / 240)
        elif dya < 0:
            spacing = ('exact', -dya / 20)
        else:
            spacing = ('atLeast', dya / 20)
    return dict(
        align=align,
        left=tw((0x845E, 0x840F)), right=tw((0x845D, 0x840E)),
        first=tw((0x8460, 0x8411)),
        before=_u16(pr[0xA413]) / 20 if 0xA413 in pr else 0.0,
        after=_u16(pr[0xA414]) / 20 if 0xA414 in pr else 0.0,
        spacing=spacing,
        keep=bool(pr.get(0x2405, b'\0')[0]),
        keepNext=bool(pr.get(0x2406, b'\0')[0]),
        pageBreakBefore=bool(pr.get(0x2407, b'\0')[0]),
        widowControl=bool(pr.get(0x2431, b'\1')[0]),
        tabs=_tabs(doc, para),
    )


def default_tab(doc):
    """The document's default tab stop interval (Dop's dxaTab), in pt."""
    fc, lcb = doc.fclcb(31)
    dop = doc.table[fc:fc + lcb]
    return _u16(dop[10:12]) / 20 if len(dop) >= 12 else 36.0


# ---------------------------------------------------------------------------
# Table rows


def _brc80_list(a, n):
    out = []
    for k in range(n):
        b = a[4 * k:4 * k + 4]
        if len(b) < 4 or b == b'\xff' * 4 or b[1] in (0, 0xFF):
            out.append(None)
        else:
            out.append(b[0] / 8)
    return out


def row_format(doc, block):
    """A table row's geometry, relative to the left margin: each cell's
    edges, padding (left, right, top, bottom), vertical alignment and the
    borders its TC gives; the table's six borders (top, left, bottom,
    right, inside horizontal, inside vertical) as widths; whether the
    table floats, and where."""
    mark = block['mark']
    sprms = mark['sprms']
    r = block['row']
    edges = r.get('cellEdges', [])
    n = max(len(edges) - 1, 0)
    pad = [[5.4, 5.4, 0.0, 0.0] for _ in range(n)]
    gap = mark['props'].get(0x9602)
    if gap:
        for c in pad:
            c[0] = c[1] = _i16(gap) / 20
    # The row's default padding (sprmTCellPaddingDefault, 0xD634) first,
    # for every cell, then each cell range's own (sprmTCellPadding, 0xD632)
    # in order, whatever order the file lists them in.
    ordered = [s for s in sprms if s[0] == 0xD634] + \
        [s for s in sprms if s[0] == 0xD632]
    for op, a in ordered:
        if len(a) >= 6:
            first, lim, grf, fts = a[0], a[1], a[2], a[3]
            w = _u16(a[4:6]) / 20 if fts == 3 else 0.0
            cells = range(n) if op == 0xD634 else range(first, min(lim, n))
            for c in cells:
                if grf & 1:
                    pad[c][2] = w
                if grf & 2:
                    pad[c][0] = w
                if grf & 4:
                    pad[c][3] = w
                if grf & 8:
                    pad[c][1] = w
    table_borders = [None] * 6
    tb = mark['props'].get(0xD605)
    if tb:
        table_borders = _brc80_list(tb, 6)
    tb = mark['props'].get(0xD613)
    if tb:
        table_borders = []
        for k in range(6):
            b = tb[8 * k:8 * k + 8]
            table_borders.append(None if len(b) < 8 or b[5] in (0, 0xFF)
                                 else b[4] / 8)
    pc = mark['props'].get(0x360D)
    floating = None
    if pc is not None:
        floating = dict(
            vertical=('margin', 'page', 'paragraph', '?')[(pc[0] >> 4) & 3],
            horizontal=('column', 'margin', 'page', '?')[(pc[0] >> 6) & 3],
            x=_i16(mark['props'].get(0x940E, b'\0\0')) / 20,
            y=_i16(mark['props'].get(0x940F, b'\0\0')) / 20)
    cells = []
    for k in range(n):
        c = r['cells'][k] if k < len(r.get('cells', [])) else {}
        borders = {side: (v or {}).get('width')
                   for side, v in (c.get('borders') or {}).items()}
        cells.append(dict(x0=edges[k], x1=edges[k + 1], pad=pad[k],
                          vAlign=c.get('vAlign', 'top'), borders=borders,
                          vMerge=c.get('vMerge', 0)))
    return dict(cells=cells, tableBorders=table_borders, floating=floating,
                minHeight=r['minHeight'], heightRule=r['heightRule'],
                cantSplit=r['cantSplit'])


def snap(v):
    """A border's width as the space Word gives it: up to the grid."""
    if not v:
        return 0.0
    return round(-(-v // GRID) * GRID, 2)


# ---------------------------------------------------------------------------
# Printed pieces of a paragraph


def pieces(doc, para, fields_by_begin):
    """A paragraph's printed pieces, in order, each ending with its
    character position: ('text', ch, run, cp), ('tab', run, cp),
    ('break', run, cp), ('field', field, cp) for a form field's result,
    ('picture', (width, height), run, cp) and ('mark', run, cp) for the
    paragraph or cell mark. `run` is (font, size, bold, italic, caps)."""
    out, stack = [], []
    cp = para['start']
    end = para['end']
    istd = para['istd']
    pictures = getattr(doc, 'picture_cache', None)
    if pictures is None:
        pictures = doc.picture_cache = {p['cp']: p
                                        for p in doc.picture_chars()}
    while cp < end:
        ch = doc.main[cp]
        if ch == '\x13':
            f = fields_by_begin.get(cp)
            if f is not None and not stack:
                out.append(('field', f, cp))
            stack.append(True)
            cp += 1
            continue
        if ch == '\x14' and stack:
            stack[-1] = False
            cp += 1
            continue
        if ch == '\x15' and stack:
            stack.pop()
            cp += 1
            continue
        if stack:
            cp += 1
            continue
        c = doc.chp(cp, istd)
        run = (c['font'], c['size'], c['bold'], c['italic'], c['caps'])
        if ch in '\r\x07':
            out.append(('mark', run, cp))
        elif ch == '\t':
            out.append(('tab', run, cp))
        elif ch == '\x0b':
            out.append(('break', run, cp))
        elif ch == '\x01' and cp in pictures:
            pic = pictures[cp]
            out.append(('picture', (pic['width'], pic['height']), run, cp))
        elif ch in '\x01\x08\x0c':
            pass
        elif c['hidden']:
            pass
        else:
            out.append(('text', ch.upper() if c['caps'] else ch, run, cp))
        cp += 1
    return out


def field_run(doc, f):
    c = f['chp']
    return (c['font'], c['size'], c['bold'], c['italic'], False)


def field_result_chars(f):
    r = f['field']['result']
    return sum(1 for ch in r if ch not in '\x01\x13\x14\x15')


# ---------------------------------------------------------------------------
# The height rule: laying out a paragraph, a cell and a row


def _advance(piece, doc):
    kind = piece[0]
    if kind == 'picture':
        return piece[1][0]
    if kind == 'text':
        font, size, bold, italic, _ = piece[2]
        return char_width(piece[1], font, bold, italic, size)
    if kind == 'field':
        f = piece[1]
        font, size, bold, italic, _ = field_run(doc, f)
        n = field_result_chars(f)
        w = n * char_width('\u2002', font, bold, italic, size)
        if f['kind'] == 'box':
            w += 2 * BOX_LINE
        if f['kind'] == 'hidden':
            w = n * char_width('\u2002', font, bold, italic, max(size, 1))
        return w
    return 0.0


def _size_of(piece, doc):
    if piece[0] == 'field':
        f = piece[1]
        run = field_run(doc, f)
        return run[0], run[1]
    if piece[0] in ('text', 'mark', 'tab', 'break'):
        run = piece[-2]
        return run[0], run[1]
    return None, 0


def layout_paragraph(doc, para, fields_by_begin, left, width, default_tab):
    """Lines of a paragraph set from x `left` (the text's left edge, before
    indents) in `width` points: each line with its height, ascent and
    placed pieces (x, piece). Breaks at spaces; tabs go to the next stop."""
    fmt = para_format(doc, para)
    ps = pieces(doc, para, fields_by_begin)
    origin = left
    lo = left + fmt['left']
    hi = left + width - fmt['right']
    lines = []
    cur, x = [], lo + fmt['first']
    last_space = None

    def next_tab(xpos):
        rel = xpos - origin
        for pos, jc in fmt['tabs']:
            if pos > rel + 0.01:
                return origin + pos
        if fmt['left'] > rel + 0.01 and fmt['first'] < 0:
            return lo
        k = int(rel // default_tab) + 1
        return origin + k * default_tab

    def close(items):
        lines.append(items)

    k = 0
    while k < len(ps):
        p = ps[k]
        if p[0] == 'break':
            cur.append((x, p))
            close(cur)
            cur, x, last_space = [], lo, None
            k += 1
            continue
        if p[0] == 'mark':
            cur.append((x, p))
            k += 1
            continue
        if p[0] == 'tab':
            nx = next_tab(x)
            cur.append((x, p))
            x = nx
            k += 1
            continue
        w = _advance(p, doc)
        if p[0] == 'text' and p[1] == ' ':
            cur.append((x, p))
            x += w
            last_space = len(cur)
            k += 1
            continue
        if x + w > hi + 0.01 and cur and last_space is not None:
            # Break after the last space: what follows it starts the line.
            carry = cur[last_space:]
            close(cur[:last_space])
            cur, x, last_space = [], lo, None
            for _, q in carry:
                cur.append((x, q))
                x += _advance(q, doc)
            continue
        cur.append((x, p))
        x += w
        k += 1
    close(cur)

    out = []
    for items in lines:
        asc = height = 0.0
        # A paragraph's mark sets the height of an empty line only: on a
        # line with text Word sets the mark in the line (TPWD's notice: 7 pt
        # lines 8.04 pt apart, ending in an 11 pt mark).
        empty = not any(p[0] in ('text', 'field', 'picture')
                        for _, p in items)
        for _, p in items:
            if p[0] == 'mark' and not empty:
                continue
            if p[0] == 'picture':
                # A picture sets its line: Word gives the line the
                # picture's height (TPWD's logo: 47.22 pt, nothing below).
                asc, height = max(asc, p[1][1]), max(height, p[1][1])
                continue
            font, size = _size_of(p, doc)
            if not size or size <= 1.0:
                continue
            a, h = line_metrics(font, size)
            asc, height = max(asc, a), max(height, h)
        if fmt['spacing'] and fmt['spacing'][0] == 'exact':
            height = fmt['spacing'][1]
        elif fmt['spacing'] and fmt['spacing'][0] == 'atLeast':
            height = max(height, fmt['spacing'][1])
        elif fmt['spacing'] and fmt['spacing'][0] == 'multiple':
            height = height * fmt['spacing'][1]
        printed = [(px, p) for px, p in items
                   if p[0] in ('text', 'field')]
        # Trailing spaces don't count toward the line's width.
        while printed and printed[-1][1][0] == 'text' and \
                printed[-1][1][1] == ' ':
            printed.pop()
        shift = 0.0
        if printed and fmt['align'] in ('center', 'right'):
            end = printed[-1][0] + _advance(printed[-1][1], doc)
            room = hi - end
            shift = room / 2 if fmt['align'] == 'center' else room
        out.append(dict(height=height, ascent=asc,
                        items=[(px + shift, p) for px, p in items]))
    return dict(format=fmt, lines=out,
                height=fmt['before'] + sum(l['height'] for l in out)
                + fmt['after'])


def place_lines(doc, laid, top, clip=None):
    """Labels, blanks, boxes and hidden fields of a laid-out paragraph
    whose top is at `top`: labels are the runs of text between tabs and
    fields on one line, in one face and size. Word doesn't print what a
    negative indent puts left of a table cell's edge (`clip`): TPWD's PDF
    of the PWD-885 prints the habitat heading "1.  1.  HABITAT CONTROL"
    (indented -18 pt) from its second "1.", at 47.70."""
    labels, fields = [], []
    positions = {}
    y = top + laid['format']['before']
    for line in laid['lines']:
        base = y + line['ascent']
        run = None
        for px, p in line['items']:
            positions[p[-1]] = (px, base, line)
            if clip is not None and px < clip - 0.01 and \
                    p[0] in ('text', 'field'):
                run = None
                continue
            if p[0] == 'text':
                font, size, bold, italic, _ = p[2]
                key = (font, size, bold, italic)
                if run and run['key'] == key and \
                        abs(run['end'] - px) < 0.01:
                    run['text'] += p[1]
                    run['end'] = px + _advance(p, doc)
                    continue
                run = dict(key=key, text=p[1], x=px, y=base,
                           end=px + _advance(p, doc))
                labels.append(run)
                continue
            run = None
            if p[0] == 'field':
                fields.append(dict(field=p[1], x=px, y=base,
                                   end=px + _advance(p, doc)))
            if p[0] == 'picture':
                fields.append(dict(picture=p[1], x=px, y=base - p[1][1],
                                   end=px + p[1][0]))
        y += line['height']
    out = []
    for lab in labels:
        text = lab['text']
        lead = len(text) - len(text.lstrip(' '))
        x = lab['x']
        font, size, bold, italic = lab['key']
        x += text_width(text[:lead], font, bold, italic, size)
        text = text.strip(' ')
        if not text:
            continue
        out.append(dict(text=text, x=x, y=lab['y'], font=font, size=size,
                        bold=bold, italic=italic))
    return out, fields, positions


def table_position(blocks, k):
    """Whether block k is its table's first row and its last row."""
    b = blocks[k]
    first = k == 0 or blocks[k - 1]['table'] != b['table']
    last = k == len(blocks) - 1 or blocks[k + 1]['table'] != b['table']
    return first, last


def row_spaces(doc, blocks, k):
    """The space a row gives its top border and, if it is its table's last
    row, its bottom border."""
    rf = row_format(doc, blocks[k])
    first, last = table_position(blocks, k)
    tops = [c['borders'].get('top') or 0 for c in rf['cells']]
    if first:
        top = max([rf['tableBorders'][0] or 0] + tops)
    else:
        prev = row_format(doc, blocks[k - 1])
        bottoms = [c['borders'].get('bottom') or 0 for c in prev['cells']]
        # The table's inside border counts where a cell's entry in
        # sprmTCellBrcTopStyle (0xD61A) is 000000ff, and not where every
        # entry is ffffffff: so TPWD's PDF of the PWD-885 shows it, the
        # space reserved even where nothing is drawn (5.7's 14.88 pt row).
        inside = rf['tableBorders'][4] or 0
        styles = blocks[k]['mark']['props'].get(0xD61A)
        if styles is not None and not any(
                styles[i:i + 4] == b'\x00\x00\x00\xff'
                for i in range(0, len(styles) - 3, 4)):
            inside = 0
        top = max([inside] + tops + bottoms)
    bottom = 0.0
    if last:
        bots = [c['borders'].get('bottom') or 0 for c in rf['cells']]
        bottom = max([rf['tableBorders'][2] or 0] + bots)
    return snap(top), (round((bottom // GRID) * GRID, 2) if bottom else 0.0)


def layout_row(doc, blocks, k, fields_by_begin, tab):
    """A table row by the height rule: its height and what it places, with
    y measured from the row's top and x across the page."""
    b = blocks[k]
    rf = row_format(doc, b)
    top_space, bottom_space = row_spaces(doc, blocks, k)
    cell_out = []
    for ci, cell in enumerate(rf['cells']):
        paras = b['cells'][ci] if ci < len(b['cells']) else []
        left = 72 + cell['x0'] + cell['pad'][0]
        width = cell['x1'] - cell['x0'] - cell['pad'][0] - cell['pad'][1]
        laid = [layout_paragraph(doc, p, fields_by_begin, left, width, tab)
                for p in paras]
        content = sum(lp['height'] for lp in laid) + cell['pad'][2] + \
            cell['pad'][3]
        if cell['vMerge']:
            # A cell merged down the rows: its content sets no row's height.
            content = 0.0
        cell_out.append((cell, laid, content, left, width))
    tallest = max([c[2] for c in cell_out] + [0.0])
    if rf['heightRule'] == 'exact':
        inner = rf['minHeight']
    elif rf['heightRule'] == 'atLeast':
        inner = max(rf['minHeight'], tallest)
    else:
        inner = tallest
    height = top_space + inner + bottom_space
    labels, fields, positions = [], [], {}
    for ci, (cell, laid, content, left, width) in enumerate(cell_out):
        offset = {'top': 0.0, 'center': (inner - content) / 2,
                  'bottom': inner - content}.get(cell['vAlign'], 0.0)
        if cell['vMerge']:
            offset = 0.0
        y = top_space + cell['pad'][2] + offset
        for lp in laid:
            ls, fs, pos = place_lines(doc, lp, y, clip=72 + cell['x0'])
            for item in ls + fs:
                item['hold'] = cell['vAlign']
                item['cell'] = ci
                item['cellRight'] = left + width
            labels += ls
            fields += fs
            positions.update(pos)
            y += lp['height']
    return dict(height=round(height, 2), labels=labels, fields=fields,
                positions=positions, format=rf, topSpace=top_space,
                bottomSpace=bottom_space, inner=inner,
                content=[c[2] for c in cell_out])


def blank_room(model, field):
    """The height a blank's answer may take before its row grows (design
    6.4, `room`; S06-19): the row's inner height less the rest of the
    blank's cell, that is, less the cell's content but for the blank's own
    line, which is one line of the blank's type. A blank in a paragraph
    outside a table has its own line only. Never less than that line."""
    run = field['field']['chp']
    pitch = line_metrics(run['font'], run['size'])[1]
    if 'inner' not in model or field.get('cell') is None:
        return pitch
    content = model['content'][field['cell']]
    return max(pitch, model['inner'] - content + pitch)


def layout_paragraph_block(doc, block, fields_by_begin, tab):
    """A paragraph outside a table by the height rule."""
    p = block['paragraphs'][0]
    laid = layout_paragraph(doc, p, fields_by_begin, 72.0, 468.0, tab)
    labels, fields, positions = place_lines(doc, laid, 0.0)
    for item in labels + fields:
        item['hold'] = 'top'
        item['cell'] = None
        item['cellRight'] = 72.0 + 468.0 - laid['format']['right']
    return dict(height=round(laid['height'], 2), labels=labels,
                fields=fields, positions=positions, format=laid['format'],
                lines=laid['lines'])
