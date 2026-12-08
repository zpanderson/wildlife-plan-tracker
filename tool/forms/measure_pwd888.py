"""Measure TPWD's PWD-888 from its Word file (S06-17).

Usage, from the repository root, after fetch_forms.py has filled <folder>:

    python3 -I tool/forms/measure_pwd888.py <folder>

Reads `pwd-888.doc` from <folder> (refused unless its SHA-256 is the one in
sources.py) from its bytes, and writes:

- docs/design/data/forms/pwd-888-measured.json: the source, the Word file's
  structure (page, tables, rows, page-break characters, fields, the page
  count Word stored), the logo's entry, every block from top to bottom
  (each table row and each paragraph outside a table, with its text, its
  fields and its row properties) and the 476 fields in document order,
  numbered 1 to 476 (S06-2 AC4 ties each key to one of these numbers);
- app/assets/forms/pwd_888_logo.png: the one picture in the Word file,
  byte for byte, refused unless its SHA-256 is sources.LOGO_SHA256.

The output depends only on the Word file's bytes, so running it again
gives the same files.
"""

import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True  # nothing is written beside the scripts
sys.path.insert(0, HERE)

import checked_files  # noqa: E402
import form_structure  # noqa: E402
import sources  # noqa: E402
import word_doc  # noqa: E402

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


def read(folder):
    data = checked_files.read(folder, sources.PWD888_DOC)
    doc = word_doc.Document(data)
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
    print('wrote %s' % os.path.relpath(MEASURED, ROOT))
    print('wrote %s (SHA-256 %s)' % (os.path.relpath(LOGO, ROOT),
                                     measured['logo']['sha256']))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
