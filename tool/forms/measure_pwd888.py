"""Measure TPWD's PWD-888 (S06-17).

Usage, from the repository root, after fetch_forms.py has filled <folder>:

    python3 -I tool/forms/measure_pwd888.py <folder>

Reads from <folder>, each refused unless its SHA-256 is the one in
sources.py: `pwd-888.doc` and `pwd-885.doc` (from their bytes) and
`pwd-885.pdf` (TPWD's PDF of the PWD-885, made with Word, read with
pdfminer.six). Writes:

- docs/design/data/forms/pwd-888-measured.json: the sources, the Word
  file's structure (page, tables, rows, page-break characters, fields, the
  page count Word stored), the logo's entry, TPWD's footer, every block
  from top to bottom (each table row and each paragraph outside a table)
  with its text, fields, row properties, height, basis (`measured` from
  TPWD's PDF of the PWD-885 for a block the two Word files share, or
  `computed` by the height rule), whether it starts a page, may split,
  stays with the next or floats, and what it draws (`measure_blocks`); the
  476 fields in document order, numbered 1 to 476 (S06-2 AC4 ties each key
  to one of these numbers); and the checks: how far the height rule is
  from every measured block, and the PWD-885's ten pages flowed by design
  6.7's rules from its measured blocks;
- app/assets/forms/pwd_888_logo.png: the one picture in the Word file,
  byte for byte, refused unless its SHA-256 is sources.LOGO_SHA256.

The output depends only on the three files' bytes, so running it again
gives the same files.
"""

import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True  # nothing is written beside the scripts
sys.path.insert(0, HERE)

import checked_files  # noqa: E402
import flow  # noqa: E402
import form_structure  # noqa: E402
import measure_blocks  # noqa: E402
import measure_page  # noqa: E402
import pdf_page  # noqa: E402
import sources  # noqa: E402
import word_doc  # noqa: E402
import word_model  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
MEASURED = os.path.join(ROOT, 'docs', 'design', 'data', 'forms',
                        'pwd-888-measured.json')
LOGO = os.path.join(ROOT, 'app', 'assets', 'forms', 'pwd_888_logo.png')

MARK = {'box': '[%d]', 'blank': '{%d}', 'hidden': '<%d>'}


def marked_text(doc, start, end, by_begin):
    """The text from start to end as printed, with each form field shown
    as its number: [n] a box, {n} a blank, <n> a one-point field. Cell
    ends are ' | ', paragraph ends inside a cell are '\\n', a page-break
    character is '\\f', a tab '\\t' and the picture '<logo>'."""
    out, stack = [], []
    for cp in range(start, end):
        ch = doc.main[cp]
        if ch == '\x13':
            f = by_begin.get(cp)
            if f is not None and not stack:
                out.append(MARK[f['kind']] % f['index'])
            stack.append(True)
            continue
        if ch == '\x14' and stack:
            stack[-1] = False
            continue
        if ch == '\x15' and stack:
            stack.pop()
            continue
        if stack:
            continue
        if ch == '\x07':
            out.append(' | ')
        elif ch == '\r':
            out.append('\n')
        elif ch == '\x0c':
            out.append('\f')
        elif ch == '\x0b':
            out.append('\n')
        elif ch == '\x01':
            out.append('<logo>')
        else:
            out.append(ch)
    s = ''.join(out)
    if s.endswith(' | '):
        s = s[:-3]
    return s.rstrip('\n')


def _printed(s):
    s = form_structure.visible_text(s.replace('\x07', ' ').replace('\r', ' '))
    return ' '.join(s.replace(' ', ' ').split())


def field_label(doc, field, fields_sorted, block):
    """The printed text beside a field, within its block (row or
    paragraph), whitespace collapsed: before it (back to the previous field
    or the block's start) and after it (to the next field or the block's
    end)."""
    begin, end = field['begin'], field['end']
    a, b = block['start'], block['end']
    for g in fields_sorted:
        if g['end'] < begin and g['end'] + 1 > a:
            a = g['end'] + 1
        if g['begin'] > end and g['begin'] < b:
            b = g['begin']
    return _printed(doc.main[a:begin]), _printed(doc.main[end + 1:b])


ORDER = ('band', 'side', 'vrule', 'rule', 'box', 'logo', 'text', 'blank')


def _ordered(draw):
    """Draw items in the order they are painted: bands under everything
    (TPWD's PDF paints a shaded heading's band before its text)."""
    def key(item):
        for i, k in enumerate(ORDER):
            if k in item:
                return i
        return len(ORDER)
    return sorted(draw, key=key)


def _stats(values):
    v = sorted(abs(x) for x in values)
    if not v:
        return None
    return dict(count=len(v), median=round(v[len(v) // 2], 2),
                p95=round(v[int(len(v) * 0.95)], 2), max=round(v[-1], 2))


def _footer(doc, pages):
    """TPWD's footer, from the PDF's first page (the PWD-885's), with the
    PWD-888's own form number from its Word file's footer."""
    hdd = doc.text[doc.ccp_text + doc.ccp_ftn:
                   doc.ccp_text + doc.ccp_ftn + doc.ccp_hdd]
    number = next(line.strip() for line in hdd.split('\r')
                  if line.strip().startswith('PWD '))
    out = []
    runs = {}
    for c in pages[0]['chars']:
        if c['y'] < 730:
            continue
        runs.setdefault((c['y'], c['font']), []).append(c)
    for (y, font), cs in sorted(runs.items()):
        cs.sort(key=lambda c: c['x'])
        text = ''.join(c['t'] for c in cs).strip()
        cs = [c for c in cs if c['t'].strip()]
        size = round(cs[0]['size'] * 2) / 2
        if 'Times' in font:
            center = (cs[0]['x'] + cs[-1]['x1']) / 2
            out.append(dict(pageNumber=True, center=round(center, 2),
                            y=round(y, 2), font='Times New Roman',
                            face='regular', size=size))
        else:
            if text.startswith('PWD '):
                text = number
            out.append(dict(text=text, x=round(cs[0]['x'], 2),
                            y=round(y, 2), font='Arial', face='regular',
                            size=size))
    return out


def measure_pages(folder, doc888):
    """The blocks' heights and what they draw, from TPWD's PDF of the
    PWD-885 (S06-17 AC2, AC3), with the checks."""
    doc885 = word_doc.Document(checked_files.read(folder,
                                                  sources.PWD885_DOC))
    checked_files.read(folder, sources.PWD885_PDF)
    pages = pdf_page.read(os.path.join(folder, sources.PWD885_PDF['name']))
    f888 = measure_page.Form(doc888)
    f885 = measure_page.Form(doc885)
    shared = measure_page.shared_blocks(f888, f885)
    place = measure_page.place_blocks(f885, pages)
    floats = {}
    for k, p in enumerate(place):
        if p.get('floating'):
            floats[(p['page'], k)] = measure_blocks.floating_box(f885, k,
                                                                place)
    # TPWD's logo as TPWD's PDF of the PWD-885 places it: the same picture
    # (same PNG, same size in the file) in the same cell corner.
    pic888, pic885 = doc888.picture_chars(), doc885.picture_chars()
    same_logo = (len(pic888) == len(pic885) == 1
                 and [p['bytes'] for p in doc888.pngs()]
                 == [p['bytes'] for p in doc885.pngs()]
                 and abs(pic888[0]['width'] - pic885[0]['width']) < 0.01)
    logo_885 = None
    if same_logo and pages[0]['pictures']:
        pic = pages[0]['pictures'][0]
        logo_885 = [round(pic['x0'], 2),
                    round(pic['top'] - place[0]['top'], 2),
                    round(pic['x1'] - pic['x0'], 2),
                    round(pic['bottom'] - pic['top'], 2)]
    out, problems = [], []
    d_height, d_x, d_y, d_fx, d_fy = [], [], [], [], []
    for k, b in enumerate(f888.blocks):
        m = f888.model(k)
        entry = {}
        if k in shared:
            height, draw, probs = measure_blocks.measure_block(
                f888, k, f885, shared[k], pages, place, floats)
            problems += probs
            p = place[shared[k]]
            entry['basis'] = 'measured'
            entry['from'] = dict(block=shared[k] + 1, page=p['page'] + 1,
                                 top=p['top'])
            if not p.get('floating'):
                d_height.append(height - m['height'])
                labels = [d for d in draw if 'text' in d]
                for lab, ml in zip(labels, m['labels']):
                    d_x.append(lab['x'] - ml['x'])
                    d_y.append(lab['y'] - ml['y'])
                by_n = {d.get('box', d.get('blank')): d for d in draw
                        if 'box' in d or 'blank' in d}
                for f in m['fields']:
                    if 'field' not in f or f['field']['index'] not in by_n:
                        continue
                    d = by_n[f['field']['index']]
                    d_fx.append(d['x'] - f['x'])
                    want = f['y'] if 'blank' in d else (
                        f['y'] + word_model.BOX_BOTTOM_BELOW_BASELINE
                        - d['height'])
                    d_fy.append(d['y'] - want)
        else:
            height, draw = measure_blocks.computed_block(f888, k)
            entry['basis'] = 'computed'
            if logo_885 is not None:
                for d in draw:
                    if 'logo' in d:
                        d['logo'] = logo_885
                        d['basis'] = 'measured'
        rf = (word_model.row_format(doc888, b) if b['kind'] == 'row'
              else None)
        entry['height'] = round(height, 2)
        if rf and rf['floating']:
            entry['floating'] = dict(
                vertical=rf['floating']['vertical'],
                horizontal=rf['floating']['horizontal'],
                x=rf['floating']['x'], y=rf['floating']['y'])
            entry['height'] = 0.0
        entry['startsPage'] = '\x0c' in b['text']
        if b['kind'] == 'row':
            entry['canSplit'] = not b['row']['cantSplit']
        else:
            fmt = m['format']
            lines = len(m['lines'])
            entry['canSplit'] = (not fmt['keep']) and lines >= (
                4 if fmt['widowControl'] else 2)
            if fmt['before']:
                entry['spaceBefore'] = fmt['before']
        entry['draw'] = _ordered(draw)
        out.append(entry)
    # The PWD-885's own blocks, flowed by design 6.7's rules, against
    # TPWD's PDF.
    blocks885 = []
    for k, b in enumerate(f885.blocks):
        keep = any(form_structure._flag(p['props'],
                                        form_structure.SPRM_P_KEEP_FOLLOW)
                   for p in b['paragraphs'])
        d = dict(height=place[k]['height'], startsPage='\x0c' in b['text'],
                 keepWithNext=keep, floating=bool(place[k].get('floating')))
        if b['kind'] != 'row':
            d['spaceBefore'] = f885.model(k)['format']['before']
        blocks885.append(d)
    flowed, splits = flow.flow(blocks885)
    off = 0
    for k, f in enumerate(flowed):
        top = place[k]['top']
        if f['page'] != place[k]['page'] + 1 or (
                abs(f['top'] - top) > 0.3 and
                abs(f['top'] - blocks885[k].get('spaceBefore', 0) - top)
                > 0.3):
            off += 1
    hows = {}
    for p in place:
        hows[p['how']] = hows.get(p['how'], 0) + 1
    checks = dict(
        pwd885=dict(
            blocks=len(f885.blocks), sharedWithPwd888=len(shared),
            placedBy=dict(sorted(hows.items())),
            flowedPages=max(f['page'] for f in flowed),
            pdfPages=len(pages),
            blocksNotOnTheirPdfPageAndTop=off, splits=len(splits)),
        heightRule=dict(
            about=('The height rule (word_model) against every measured '
                   'block, in points: measured less computed.'),
            blockHeight=_stats(d_height), labelStart=_stats(d_x),
            labelBaseline=_stats(d_y), fieldStart=_stats(d_fx),
            fieldTop=_stats(d_fy)))
    return out, _footer(doc888, pages), checks, problems


def read(folder):
    data = checked_files.read(folder, sources.PWD888_DOC)
    doc = word_doc.Document(data)
    page_blocks, footer, checks, problems = measure_pages(folder, doc)
    if problems:
        raise SystemExit('Not measured:\n  ' + '\n  '.join(problems))
    fields, blocks = form_structure.form_fields(doc)
    by_begin = {f['field']['begin']: f for f in fields}
    sorted_fields = [f['field'] for f in fields]

    block_out = []
    for i, b in enumerate(blocks):
        entry = dict(n=i + 1, kind=b['kind'])
        if b['kind'] == 'row':
            entry['table'] = b['table']
        else:
            entry['style'] = b['mark']['style']
        entry['text'] = marked_text(doc, b['start'], b['end'], by_begin)
        breaks = b['text'].count('\x0c')
        if breaks:
            entry['pageBreakCharacters'] = breaks
        keep = any(form_structure._flag(p['props'],
                                        form_structure.SPRM_P_KEEP_FOLLOW)
                   for p in b['paragraphs'])
        if keep:
            entry['keepWithNext'] = True
        if b['row']:
            r = b['row']
            entry['heightRule'] = r['heightRule']
            entry['minHeight'] = r['minHeight']
            entry['cantSplit'] = r['cantSplit']
            if any(p['huge'] for p in b['paragraphs']):
                entry['propertiesInDataStream'] = True
        entry['fields'] = [f['index'] for f in fields if f['block'] == i]
        entry.update(page_blocks[i])
        block_out.append(entry)

    field_out = []
    for f in fields:
        ff = f['field']['ffdata']
        c = f['chp']
        before, after = field_label(doc, f['field'], sorted_fields,
                                    blocks[f['block']])
        field_out.append(dict(
            n=f['index'], kind=f['kind'], block=f['block'] + 1,
            font=c['font'], size=c['size'], bold=c['bold'],
            before=before, after=after, status=ff['status'].strip()))

    pngs = doc.pngs()
    pictures = doc.picture_chars()
    if len(pngs) != 1 or len(pictures) != 1:
        raise SystemExit('Expected one picture, found %d PNGs and %d '
                         'picture characters' % (len(pngs), len(pictures)))
    png, pic = pngs[0], pictures[0]
    if not pic['location'] <= png['offset'] < pic['location'] + pic['lcb']:
        raise SystemExit('The PNG is not the picture character\'s')
    logo_hash = checked_files.sha256(png['bytes'])
    if logo_hash != sources.LOGO_SHA256:
        raise SystemExit('The logo\'s SHA-256 is %s, expected %s'
                         % (logo_hash, sources.LOGO_SHA256))

    kinds = {k: sum(1 for f in fields if f['kind'] == k)
             for k in ('box', 'blank', 'hidden')}
    break_rows = [dict(block=i + 1, characters=n)
                  for i, n in form_structure.page_break_rows(blocks)]
    measured = dict(
        format=1,
        form='pwd888',
        about=('TPWD\'s form PWD 888-W7000 (07/08), read from its Word '
               'file\'s bytes by tool/forms/measure_pwd888.py (S06-17). '
               'Generated: do not edit by hand.'),
        source=dict(
            name=sources.PWD888_DOC['title'], url=sources.PWD888_DOC['url'],
            sha256=doc.sha256, bytes=len(data),
            retrieved=sources.PWD888_DOC['retrieved']),
        measuredOn=[dict(name=s['title'], url=s['url'], sha256=s['sha256'],
                         bytes=s['bytes'], retrieved=s['retrieved'])
                    for s in (sources.PWD885_DOC, sources.PWD885_PDF)],
        structure=dict(
            page=doc.page(),
            storedPageCount=doc.stored_page_count(),
            tables=max(b['table'] or 0 for b in blocks),
            rows=sum(1 for b in blocks if b['kind'] == 'row'),
            paragraphsOutsideTables=sum(1 for b in blocks
                                        if b['kind'] == 'paragraph'),
            rowsWithPropertiesInDataStream=sum(
                1 for b in block_out if b.get('propertiesInDataStream')),
            pageBreakCharacters=doc.main.count('\x0c'),
            pageBreakRows=break_rows,
            fields=dict(total=len(fields), **kinds)),
        logo=dict(
            sha256=logo_hash, bytes=len(png['bytes']),
            pixels=[png['width'], png['height']],
            dataStreamOffset=png['offset'],
            placed=[round(pic['width'], 2), round(pic['height'], 2)],
            block=1),
        page=dict(width=doc.page()['width'], height=doc.page()['height'],
                  top=doc.page()['top'],
                  bottom=doc.page()['height'] - doc.page()['bottom']),
        footer=footer,
        checks=checks,
        blocks=block_out,
        fields=field_out,
    )
    return measured, png['bytes']


def dump(measured):
    """JSON with one block and one field to a line, so a change shows as
    the lines it touches."""
    lines = ['{']
    keys = list(measured)
    for k, key in enumerate(keys):
        value = measured[key]
        comma = ',' if k < len(keys) - 1 else ''
        if isinstance(value, list):
            lines.append('  %s: [' % json.dumps(key))
            for j, item in enumerate(value):
                lines.append('    %s%s' % (
                    json.dumps(item, ensure_ascii=False),
                    ',' if j < len(value) - 1 else ''))
            lines.append('  ]%s' % comma)
        else:
            lines.append('  %s: %s%s' % (
                json.dumps(key), json.dumps(value, ensure_ascii=False),
                comma))
    lines.append('}')
    return '\n'.join(lines) + '\n'


def main(argv):
    if len(argv) != 2:
        print('Usage: python3 -I tool/forms/measure_pwd888.py <folder>')
        return 64
    measured, logo = read(argv[1])
    os.makedirs(os.path.dirname(MEASURED), exist_ok=True)
    with open(MEASURED, 'w', encoding='utf-8', newline='\n') as f:
        f.write(dump(measured))
    os.makedirs(os.path.dirname(LOGO), exist_ok=True)
    with open(LOGO, 'wb') as f:
        f.write(logo)
    s = measured['structure']
    print('%d tables, %d rows, %d page-break characters in %d rows, '
          'fields %s, Word\'s page count %s'
          % (s['tables'], s['rows'], s['pageBreakCharacters'],
             len(s['pageBreakRows']), s['fields'], s['storedPageCount']))
    bases = {}
    for b in measured['blocks']:
        bases[b['basis']] = bases.get(b['basis'], 0) + 1
    print('blocks: %s' % bases)
    print('computed: %s' % ', '.join(str(b['n']) for b in measured['blocks']
                                     if b['basis'] == 'computed'))
    print('checks: %s' % json.dumps(measured['checks']))
    print('wrote %s' % os.path.relpath(MEASURED, ROOT))
    print('wrote %s (SHA-256 %s)' % (os.path.relpath(LOGO, ROOT),
                                     measured['logo']['sha256']))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
