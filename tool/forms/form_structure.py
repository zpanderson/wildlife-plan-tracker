"""The structure of a TPWD form's Word file, from `word_doc` (S06-17).

Groups the main text's paragraphs into blocks, in document order: each
table row is a block (with its cells and its row properties), and each
paragraph outside a table is a block. Classifies the form fields the way
the PWD-888 uses them (design 2 and 5.7):

- `box`: a text field drawn as a check box, 8 pt with a border round it,
  checked by typing an X;
- `hidden`: a one-point field that prints nothing (it holds the help text
  a screen reader speaks);
- `blank`: every other text field, a blank to type in.
"""

import bisect
import struct


SPRM_P_IN_TABLE = 0x2416
SPRM_P_TTP = 0x2417
SPRM_P_KEEP = 0x2405
SPRM_P_KEEP_FOLLOW = 0x2406
SPRM_P_PAGE_BREAK_BEFORE = 0x2407
SPRM_T_CANT_SPLIT = 0x3403
SPRM_T_CANT_SPLIT90 = 0x3466
SPRM_T_ROW_HEIGHT = 0x9407
SPRM_T_DEF_TABLE = 0xD608
SPRM_T_DEF_TABLE_SHD80 = 0xD609
SPRM_T_DEF_TABLE_SHD = 0xD612


def _flag(props, op):
    a = props.get(op)
    return bool(a and a[0])


def visible_text(s):
    """Text as printed: field codes dropped, field results kept, marks
    turned into spaces or removed."""
    out, stack = [], []
    for ch in s:
        if ch == '\x13':
            stack.append(True)
            continue
        if ch == '\x14' and stack:
            stack[-1] = False
            continue
        if ch == '\x15' and stack:
            stack.pop()
            continue
        if stack and stack[-1]:
            continue
        if ch in '\r\x07\x0c\x01':
            continue
        if ch == '\x0b':
            out.append('\n')
        elif ch == '\t':
            out.append('\t')
        else:
            out.append(ch)
    return ''.join(out)


def row_properties(props):
    """A table row's properties from its row-end mark's sprms."""
    out = dict(cantSplit=_flag(props, SPRM_T_CANT_SPLIT)
               or _flag(props, SPRM_T_CANT_SPLIT90))
    h = props.get(SPRM_T_ROW_HEIGHT)
    if h is not None:
        v = struct.unpack('<h', h[:2])[0]
        out['heightRule'] = 'exact' if v < 0 else ('auto' if v == 0
                                                   else 'atLeast')
        out['minHeight'] = abs(v) / 20
    else:
        out['heightRule'] = 'auto'
        out['minHeight'] = 0
    d = props.get(SPRM_T_DEF_TABLE)
    if d:
        n = d[0]
        centers = struct.unpack_from('<%dh' % (n + 1), d, 1)
        out['cellEdges'] = [c / 20 for c in centers]
        tcs = d[1 + 2 * (n + 1):]
        cells = []
        for k in range(n):
            tc = tcs[20 * k:20 * (k + 1)]
            if len(tc) < 20:
                cells.append({})
                continue
            grf = struct.unpack_from('<H', tc, 0)[0]
            borders = []
            for b in range(4):  # top, left, bottom, right (Brc80)
                brc = tc[4 + 4 * b:8 + 4 * b]
                width8 = brc[0]
                btype = brc[1]
                borders.append(None if btype in (0, 0xFF) or brc == b'\xff'
                               * 4 else dict(width=width8 / 8, type=btype))
            # TCGRF: horzMerge (bits 0-1), vertMerge (5-6), vertAlign (7-8)
            cells.append(dict(hMerge=grf & 3, vMerge=(grf >> 5) & 3,
                              vAlign=('top', 'center', 'bottom',
                                      '?')[(grf >> 7) & 3],
                              borders=dict(zip(['top', 'left', 'bottom',
                                                'right'], borders))))
        out['cells'] = cells
    shd = props.get(SPRM_T_DEF_TABLE_SHD)
    if shd:
        out['shading'] = [shd[i:i + 10].hex()
                          for i in range(0, len(shd) - 9, 10)]
    return out


def blocks(doc):
    """The form from top to bottom: table rows and paragraphs outside
    tables, each with its paragraphs, text and table number."""
    paras = doc.paragraphs()
    out = []
    table = 0
    current_row = []
    prev_in_table = False
    for p in paras:
        in_table = _flag(p['props'], SPRM_P_IN_TABLE)
        if in_table:
            if not prev_in_table and not current_row:
                table += 1
            current_row.append(p)
            if _flag(p['props'], SPRM_P_TTP):
                cells, cell = [], []
                for q in current_row[:-1]:
                    cell.append(q)
                    if q['text'].endswith('\x07'):
                        cells.append(cell)
                        cell = []
                if cell:
                    cells.append(cell)
                text = ''.join(q['text'] for q in current_row)
                out.append(dict(kind='row', table=table,
                                start=current_row[0]['start'],
                                end=p['end'], text=text, cells=cells,
                                paragraphs=list(current_row), mark=p,
                                row=row_properties(p['props'])))
                current_row = []
            prev_in_table = True
        else:
            out.append(dict(kind='paragraph', table=None, start=p['start'],
                            end=p['end'], text=p['text'], cells=None,
                            paragraphs=[p], mark=p, row=None))
            prev_in_table = False
    return out


def classify(doc, field):
    """box, blank or hidden, with the result run's type."""
    first = field['sep'] + 1 if field['sep'] is not None else field['begin']
    para_istd = 0
    for p in doc.paragraphs_cache:
        if p['start'] <= first < p['end']:
            para_istd = p['istd']
            break
    c = doc.chp(first, para_istd)
    if c['size'] <= 1:
        kind = 'hidden'
    elif c['border']:
        kind = 'box'
    else:
        kind = 'blank'
    return kind, c


def form_fields(doc):
    """The form fields in document order, numbered from 1, each with its
    kind, type, FFData and the block it is in."""
    doc.paragraphs_cache = doc.paragraphs()
    bl = blocks(doc)
    starts = [b['start'] for b in bl]
    out = []
    for f in doc.fields():
        if not f['ffdata']:
            continue
        kind, c = classify(doc, f)
        k = bisect.bisect_right(starts, f['begin']) - 1
        out.append(dict(field=f, kind=kind, chp=c, block=k))
    for i, x in enumerate(out):
        x['index'] = i + 1
    return out, bl


def page_break_rows(bl):
    """Blocks holding page-break characters (0x0C), with how many."""
    return [(i, b['text'].count('\x0c')) for i, b in enumerate(bl)
            if '\x0c' in b['text']]


