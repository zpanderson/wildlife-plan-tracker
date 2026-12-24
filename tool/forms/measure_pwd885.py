"""Write TPWD's plan form, the PWD-885, as data (S14-1; plan-reading
design 6.3, D97, D99).

Usage, from the repository root, after fetch_forms.py has filled <folder>
and app/tool/read_pdf_characters.dart has read <folder>/pwd-885.pdf:

    python3 -I tool/forms/measure_pwd885.py <folder>

Reads from <folder> `pwd-885.doc` and `pwd-885.pdf`, each refused unless its
SHA-256 is the one in sources.py, and `pwd-885.characters.json`, the PDF's
characters as PDFium gives them to the app. Takes the names from
`pwd885_fields.py` (written by hand) and, for Part VIII, from
app/assets/forms/pwd_888.json. Writes app/assets/forms/pwd_885.json:

- `form`: which form this is, and the words that tell it apart;
- `parts` and `items`: the form's headings, and Part VIII's 58 items;
- `anchors`: every printed run of the form's wording, with its rectangle;
- `fields`: the 556 fields in the Word file's order, each box and blank
  with its anchor, its side of the anchor and its place;
- `shape`: the Word file's wording between its fields, and its SHA-256.

A run of wording is found on the PDF by its own words, nearest to where
the height rule (`word_model`) puts it; a box or a blank by where its row's
wording was found. The script stops, writing nothing, if anything printed
is no anchor's, if a box or blank isn't found or is found twice, or if a
field's label isn't what its anchor says.

The output depends only on TPWD's files, the two files of names and
PDFium, so running it again gives the same file.
"""

import hashlib
import json
import os
import re
import statistics
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True  # nothing is written beside the scripts
sys.path.insert(0, HERE)

import checked_files  # noqa: E402
import measure_page  # noqa: E402
import pdf_page  # noqa: E402
import pwd885_fields as names  # noqa: E402
import sources  # noqa: E402
import word_doc  # noqa: E402
import word_model  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
FORMS = os.path.join(ROOT, 'app', 'assets', 'forms')
PWD888 = os.path.join(FORMS, 'pwd_888.json')
OUT = os.path.join(FORMS, 'pwd_885.json')
CHARACTERS = 'pwd-885.characters.json'

SPRM_T_JC = (0x5400, 0x548A)  # a table row's alignment on the page
FOOTER_TOP = 725.0  # below it, TPWD's footer
# How far (pt) wording may be from where the height rule puts it, down the
# page: three rows of Part VI are taller on the PDF than by the rule.
DOWN = 16.0
NEAR = 4.0  # and a box or blank from where its row's wording puts it
# Arial's ascent and descent (hhea), in ems: the height of a line of type,
# for a blank's place.
ASCENT, DESCENT = 0.905, 0.212


class NotMeasured(SystemExit):
    pass


def r1(v):
    return round(v + 0.0, 1)


def squeeze(text):
    return ' '.join(text.replace('\u2002', ' ').replace('\xa0', ' ').split())


def bare(text):
    """Letters and digits only, lowercase: how wordings are compared (the
    app's `comparableWording`)."""
    return re.sub('[^a-z0-9]', '', text.lower())


# ---------------------------------------------------------------------------
# The wording, run by run


def word_runs(form, block):
    """A block's printed runs, in order: characters with no field, tab,
    line break or three spaces between them, each character with its cp.
    Bold and italic don't end a run: the app's readers don't see them. What
    a negative indent puts left of its cell is left out: Word doesn't print
    it (`word_model.place_lines`)."""
    clips = _cell_edges(form, block)
    positions = form.model(block)['positions']
    runs = []
    for para in form.blocks[block]['paragraphs']:
        run, spaces = [], 0
        clip = clips.get(para['start'])
        for piece in form.pieces(para):
            if clip is not None and piece[0] == 'text' and \
                    positions[piece[3]][0] < clip - 0.01:
                continue
            if piece[0] == 'text' and piece[1].isspace():
                spaces += 1
                if run:
                    run.append((piece[1], piece[3]))
                continue
            if piece[0] == 'text':
                if run and spaces >= 3:
                    runs.append(run)
                    run = []
                run.append((piece[1], piece[3]))
                spaces = 0
                continue
            if run:
                runs.append(run)
                run = []
            spaces = 0
        if run:
            runs.append(run)
    return [_strip(run) for run in runs]


def _cell_edges(form, block):
    """The left edge of each paragraph's cell, by the paragraph's start."""
    b = form.blocks[block]
    if b['kind'] != 'row':
        return {}
    cells = word_model.row_format(form.doc, b)['cells']
    return {p['start']: 72 + cell['x0']
            for cell, paras in zip(cells, b['cells']) for p in paras}


def _strip(run):
    while run and run[-1][0].isspace():
        run = run[:-1]
    return run


def page_lines(page):
    """The page's printed characters by baseline, each line from left to
    right."""
    lines = []
    for c in sorted((c for c in page['chars'] if c['t'].strip()
                     and c['size'] >= 2 and c['y'] < FOOTER_TOP),
                    key=lambda c: c['y']):
        if lines and c['y'] - lines[-1]['y'] < 0.3:
            lines[-1]['chars'].append(c)
        else:
            lines.append(dict(y=c['y'], chars=[c]))
    for line in lines:
        line['chars'].sort(key=lambda c: c['x'])
        line['text'] = ''.join(c['t'] for c in line['chars'])
    return lines


def table_shift(form, block):
    """How far a table row is moved across the page by its table's
    alignment, which the height rule leaves out (the PWD-888 has no
    centered table; the PWD-885's Part II is one)."""
    b = form.blocks[block]
    if b['kind'] != 'row':
        return 0.0
    aligned = [struct.unpack('<H', b['mark']['props'][op][:2])[0]
               for op in SPRM_T_JC if op in b['mark']['props']]
    if 1 not in aligned:
        return 0.0
    cells = word_model.row_format(form.doc, b)['cells']
    width = cells[-1]['x1'] - cells[0]['x0']
    return (468.0 - width) / 2 - cells[0]['x0']


def expected_shift(form, block, place):
    """From the height rule's place for a block to the page's."""
    dx, dy = table_shift(form, block), place[block]['top']
    if place[block].get('floating'):
        fl = word_model.row_format(form.doc, form.blocks[block])['floating']
        dx += fl['x'] - (0.0 if fl['horizontal'] == 'column' else 72.0)
        dy += fl['y']
    return dx, dy


def find_run(text, lines, used, x, y, whole):
    """The nearest line holding `text` (no spaces) near x, y, as its
    characters; `whole`, or as much of its start as ends the line."""
    best = None
    for line in lines:
        if abs(line['y'] - y) > DOWN:
            continue
        for size in ([len(text)] if whole else range(len(text), 2, -1)):
            at, found = -1, False
            while True:
                at = line['text'].find(text[:size], at + 1)
                if at < 0:
                    break
                chars = line['chars'][at:at + size]
                if any(id(c) in used for c in chars):
                    continue
                if size < len(text) and at + size < len(line['chars']) and \
                        line['chars'][at + size]['x'] - chars[-1]['x1'] < 20:
                    continue  # the line goes on: not where the text wraps
                away = 2 * abs(line['y'] - y)
                if x is not None:
                    away += abs(chars[0]['x'] - x)
                if best is None or away < best[0]:
                    best = (away, chars)
                found = True
            if found:
                break
    return best[1] if best else None


def find_wording(form, pages, place):
    """Each printed run on the PDF: its text, page, characters and block,
    in the Word file's order. Also each block's shift on the page, from its
    own wording."""
    lines = [page_lines(p) for p in pages]
    used = set()
    out, shifts, unprinted = [], {}, []
    for k in range(len(form.blocks)):
        page = place[k]['page']
        dx, dy = expected_shift(form, k, place)
        positions = form.model(k)['positions']
        xs, ys = [], []
        for run in word_runs(form, k):
            first = positions.get(run[0][1])
            x = first[0] + dx if first else None
            y = (first[1] if first else 0.0) + dy
            left = run
            while left:
                text = ''.join(c for c, _ in left if not c.isspace())
                chars = find_run(text, lines[page], used, x, y, True) or \
                    find_run(text, lines[page], used, x, y, False)
                if chars is None:
                    unprinted.append((k, text))
                    break
                used.update(id(c) for c in chars)
                part, n = [], 0
                while n < len(chars):
                    part.append(left[len(part)])
                    n += not part[-1][0].isspace()
                left = left[len(part):]
                while left and left[0][0].isspace():
                    left = left[1:]
                out.append(dict(text=squeeze(''.join(c for c, _ in part)),
                                page=page, chars=chars, block=k,
                                begin=part[0][1]))
                printed = [cp for c, cp in part if not c.isspace()]
                for cp, c in zip(printed, chars):
                    if cp in positions:
                        xs.append(c['x'] - positions[cp][0])
                        ys.append(c['y'] - positions[cp][1])
                # The rest of a wrapped run starts the next line.
                x, y = None, chars[0]['y'] + 1.15 * chars[0]['size']
        shifts[k] = (statistics.median(xs) if xs else dx,
                     statistics.median(ys) if ys else dy)
    spare = [(i + 1, c['t'], c['x'], c['y']) for i, page in enumerate(lines)
             for line in page for c in line['chars'] if id(c) not in used]
    return out, shifts, unprinted, spare


def add_rectangles(runs, pages, characters):
    """Each run's rectangle: the smallest around its characters as PDFium
    draws them. PDFium must read every character the way it is printed."""
    taken = set()
    for run in runs:
        boxes = []
        for c in run['chars']:
            best = None
            for i, (t, left, top, right, bottom) in enumerate(
                    characters[run['page']]['characters']):
                if t != c['t'] or (run['page'], i) in taken:
                    continue
                if not c['y'] - 1.2 * c['size'] < top <= bottom < \
                        c['y'] + 0.5 * c['size']:
                    continue
                away = abs(left - c['x'])
                if away < 2.5 and (best is None or away < best[0]):
                    best = (away, i, (left, top, right, bottom))
            if best is None:
                raise NotMeasured('PDFium has no %r at %.1f, %.1f of page %d'
                                  % (c['t'], c['x'], c['y'],
                                     run['page'] + 1))
            taken.add((run['page'], best[1]))
            boxes.append(best[2])
        run['place'] = (min(b[0] for b in boxes), min(b[1] for b in boxes),
                        max(b[2] for b in boxes), max(b[3] for b in boxes))


# ---------------------------------------------------------------------------
# The boxes and blanks


def find_fields(form, pages, place, shifts):
    """Each box's edges, and each blank's line of type from its first en
    space to its cell's right edge: number -> page and rectangle."""
    boxes = [measure_page._boxes(p['shapes'])[0] for p in pages]
    out, taken, problems = {}, set(), []
    for k in range(len(form.blocks)):
        page = place[k]['page']
        dx, dy = shifts[k]
        for f in form.model(k)['fields']:
            if 'field' not in f or f['field']['kind'] == 'hidden':
                continue
            n, run = f['field']['index'], f['field']['chp']
            x, y = f['x'] + dx, f['y'] + dy
            if f['field']['kind'] == 'box':
                y += word_model.BOX_BOTTOM_BELOW_BASELINE
                near = [(abs(b['x0'] - x) + abs(b['bottom'] - y), i, b)
                        for i, b in enumerate(boxes[page])]
            else:
                near = [(abs(c['x'] - x) + abs(c['y'] - y), i, c)
                        for i, c in enumerate(pages[page]['chars'])
                        if not c['t'].strip()
                        and abs(c['size'] - run['size']) < 0.3]
            near = [e for e in near if e[0] < 2 * NEAR]
            if not near:
                problems.append('field %d not found on page %d near '
                                '%.1f, %.1f' % (n, page + 1, x, y))
                continue
            _, i, hit = min(near, key=lambda e: e[0])
            key = (page, f['field']['kind'], i)
            if key in taken:
                problems.append('field %d is where another field is' % n)
            taken.add(key)
            if f['field']['kind'] == 'box':
                rect = (hit['x0'], hit['top'], hit['x1'], hit['bottom'])
            else:
                rect = (hit['x'], hit['y'] - ASCENT * run['size'],
                        f['cellRight'] + dx,
                        hit['y'] + DESCENT * run['size'])
            out[n] = dict(page=page, place=rect)
    for page, found in enumerate(boxes):
        for i in range(len(found)):
            if (page, 'box', i) not in taken:
                problems.append('a box on page %d is no field\'s' % (page + 1))
    if problems:
        raise NotMeasured('Not measured:\n  ' + '\n  '.join(problems))
    return out


def anchor_for(n, kind, spot, runs):
    """The wording a field sits beside, and its side of it."""
    left, top, right, bottom = spot['place']
    middle = (top + bottom) / 2
    here = [(i, r) for i, r in enumerate(runs) if r['page'] == spot['page']]

    def level(r):
        a = r['place']
        return abs((a[1] + a[3]) / 2 - middle) < 0.75 * (a[3] - a[1]) + 1.0

    def across(r):
        a = r['place']
        return min(a[2], right) - max(a[0], left) > 0
    if kind == 'box':
        side = 'left'
        near = [(r['place'][0] - right, i) for i, r in here
                if level(r) and r['place'][0] > left]
    elif n in names.UNDER:
        side = 'under'
        near = [(top - r['place'][3], i) for i, r in here
                if r['place'][3] < middle and across(r)]
    elif n in names.OVER:
        side = 'over'
        near = [(r['place'][1] - bottom, i) for i, r in here
                if r['place'][1] > middle and across(r)]
    else:
        side = 'right'
        near = [(left - r['place'][2], i) for i, r in here
                if level(r) and r['place'][0] < left]
    if not near:
        raise NotMeasured('field %d has no wording on its %s'
                          % (n, dict(left='right', right='left', under='top',
                                     over='foot')[side]))
    return min(near)[1], side


# ---------------------------------------------------------------------------
# The names


def part8_names(form888):
    """Part VIII's names from the PWD-888's Part IV: the items, and by
    field number the key, label, what it is printed under and the item."""
    items, fields = [], {}

    def walk(entry, path, item, above, above_label):
        fill = entry.get('fill', {})
        key = '%s.%s' % (path, entry['key'])
        label = entry.get('label')
        group = entry.get('group')
        if label is None:
            # An item's own box is named by the item, and a "describe"
            # blank by its box.
            label, group = above_label, group or above
        elif group is None and path != item['key']:
            group = above_label
        rows = [(key, label, group, entry['wordField'])] \
            if 'options' not in entry else [
                ('%s.%s' % (key, o['key']), o['label'], label,
                 o['wordField']) for o in entry['options']]
        for full, text, under, number in rows:
            fields[number + names.PART8_OFFSET] = dict(
                item=item['key'], key=full, label=text, group=under,
                rule=fill.get('rule'), catalogKeys=fill.get('catalogKeys'))
        for child in entry.get('fields', []):
            walk(child, key, item, group, label)

    for part in form888['parts']:
        if not part['key'].startswith('part4.'):
            continue
        for item in part['items']:
            entry = dict(key=item['key'],
                         part=part['key'].replace('part4', 'part8'),
                         activity=part['activity'], title=item['title'])
            if 'note' in item:
                entry['note'] = item['note']
            entry['catalogKeys'] = item['catalogKeys']
            items.append(entry)
            for f in item['fields']:
                walk(f, item['key'], item, None, item['title'])
    return items, fields


def part8_target(entry, item):
    """What a field of Part VIII fills, or is shown beside."""
    key = entry['key']
    if key in names.AMOUNTS:
        unit, printed, only = names.AMOUNTS[key]
        target = names.fill('practice.targetAmount', unit=unit)
        if not printed:
            target['unitOnForm'] = False
        if only:
            target['catalogKeys'] = only
        return target
    if key.endswith('.checked'):
        return names.fill('practice.catalogKey')
    if entry['rule'] in names.DATE_RULES or key in names.DATES:
        target = dict(beside='dates')
    elif key == item['key'] + '.additional':
        target = dict(beside='notes')
    else:
        target = dict(beside='words')
    only = names.NARROWED.get(key) or entry['catalogKeys']
    if key in names.NARROWED or only and only != item['catalogKeys']:
        target['catalogKeys'] = only
    return target


def _help(form, n):
    """What Word's status bar, or its help, says for a one-point field with
    no wording before it."""
    data = form.fields[n - 1]['field']['ffdata']
    return squeeze(data['status'].replace('[info.]', '')) or \
        squeeze(data['help'])


def name_fields(form, wording):
    """The 556 fields' names and targets, with the 58 items."""
    with open(PWD888, encoding='utf-8') as f:
        form888 = json.load(f)
    items, part8 = part8_names(form888)
    by_key = {i['key']: i for i in items}
    first, last = names.PART8
    printed = {f['index'] for f in form.fields if f['kind'] != 'hidden'}
    wanted = {n for n in printed if first <= n <= last}
    if set(part8) != wanted:
        raise NotMeasured('Part VIII is not the PWD-888\'s Part IV: %s'
                          % sorted(set(part8) ^ wanted))
    if set(names.HAND) != printed - wanted:
        raise NotMeasured('Fields without a name, or named twice: %s'
                          % sorted(set(names.HAND) ^ (printed - wanted)))
    used = set(names.AMOUNTS) | set(names.NARROWED) | names.DATES
    if used - {e['key'] for e in part8.values()}:
        raise NotMeasured('No such field: %s'
                          % sorted(used - {e['key'] for e in part8.values()}))
    kinds = {f['index']: f['kind'] for f in form.fields}
    out, item, seen = [], None, set()
    for n in range(1, len(form.fields) + 1):
        entry = dict(n=n, kind=kinds[n])
        if n in part8:
            item = by_key[part8[n]['item']]
            entry.update(item=item['key'], key=part8[n]['key'],
                         label=part8[n]['label'], group=part8[n]['group'],
                         target=part8_target(part8[n], item))
        elif n in names.HAND:
            part, key, label, group, target = names.HAND[n]
            entry.update(part=part, key='%s.%s' % (part, key), label=label,
                         group=group, target=target)
        else:
            # A one-point field: named by the wording before it. In Part
            # VIII it is its next item's, or a part's heading.
            part = next((p for end, p in names.PART_ENDS if n <= end), None)
            if first <= n <= last:
                ahead = part8[next(m for m in sorted(part8) if m > n)]
                part = by_key[ahead['item']]['part']
            elif n == 100:
                part = 'part8.habitat'
            entry.update(part=part, key='%s.help_%d' % (part, n),
                         label=wording[n - 1] or _help(form, n), group=None,
                         target=None)
        if entry['key'] in seen:
            raise NotMeasured('The key %s is used twice' % entry['key'])
        seen.add(entry['key'])
        out.append(entry)
    return items, out


# ---------------------------------------------------------------------------
# The Word file's shape


def wording_between(form):
    """What the Word file says before each of its fields, back to the field
    before it, and after the last: one more than there are fields. Fields'
    own texts and codes are left out."""
    marks = [f['field'] for f in form.fields]
    out, start = [], 0
    for f in marks + [None]:
        end = f['begin'] if f else len(form.doc.main)
        text = form.doc.main[start:end]
        text = re.sub('[\x07\r\x0b\x0c\t]', ' ', text)
        out.append(squeeze(re.sub('[\x00-\x1f]', '', text)))
        start = f['end'] + 1 if f else end
    return out


def shape_hash(wording):
    return hashlib.sha256('|'.join(bare(w) for w in wording)
                          .encode('ascii')).hexdigest()


# ---------------------------------------------------------------------------


def check_labels(fields, anchors, runs):
    """Each label must be what is printed beside its field: its anchor
    starts the label, ends it (a label over two lines) or is it. A label
    over its blank is in the anchor's paragraph."""
    problems = []
    for f in fields:
        if f['kind'] == 'hidden':
            continue
        printed = anchors[f['anchor'] - 1]['text']
        label, beside = bare(f['label']), bare(printed)
        if not label:  # "#"
            label, beside = f['label'], printed
        block = runs[f['anchor'] - 1]['block']
        if f['side'] == 'under' and label in bare(''.join(
                r['text'] for r in runs if r['block'] == block)):
            continue
        if not (label.startswith(beside) or label.endswith(beside)
                or beside.startswith(label) or beside.endswith(label)):
            problems.append('field %d is %r, and beside it is %r'
                            % (f['n'], f['label'], printed))
    if problems:
        raise NotMeasured('Labels:\n  ' + '\n  '.join(problems))


def form_entry(form888, pages):
    credit = form888['source']
    word, pdf = sources.PWD885_DOC, sources.PWD885_PDF
    return dict(
        id='pwd885', number='PWD 885-W7000', edition='07/08',
        code='PWD-885',
        name='Texas Parks and Wildlife Department: Wildlife Management '
        'Plan (PWD-885)',
        publisher=credit['publisher'],
        title=['1-D-1 Open Space Agricultural Valuation',
               'Wildlife Management Plan for the Year(s)'],
        footer='PWD 885-W7000 (07/08)',
        pages=len(pages), width=r1(pages[0]['width']),
        height=r1(pages[0]['height']),
        files=[dict(name=s['title'], url=s['url'], sha256=s['sha256'],
                    retrieved=s['retrieved']) for s in (word, pdf)],
        credit=credit['credit'], terms=credit['terms'])


def measure(folder):
    doc = word_doc.Document(checked_files.read(folder, sources.PWD885_DOC))
    checked_files.read(folder, sources.PWD885_PDF)
    pages = pdf_page.read(os.path.join(folder, sources.PWD885_PDF['name']))
    with open(os.path.join(folder, CHARACTERS), encoding='utf-8') as f:
        characters = json.load(f)['pages']
    form = measure_page.Form(doc)
    place = measure_page.place_blocks(form, pages)
    runs, shifts, unprinted, spare = find_wording(form, pages, place)
    if unprinted:
        raise NotMeasured('In the Word file and not on the PDF:\n  '
                          + '\n  '.join('block %d: %r' % (k + 1, text)
                                        for k, text in unprinted))
    if spare:
        raise NotMeasured('Printed, and no anchor\'s:\n  ' + '\n  '.join(
            'page %d: %r at %.1f, %.1f' % s for s in spare))
    add_rectangles(runs, pages, characters)
    spots = find_fields(form, pages, place, shifts)
    wording = wording_between(form)
    items, fields = name_fields(form, wording)
    anchors = [dict(id=i + 1, page=r['page'] + 1, text=r['text'],
                    place=[r1(v) for v in r['place']])
               for i, r in enumerate(runs)]
    for f in fields:
        if f['kind'] == 'hidden':
            continue
        at, side = anchor_for(f['n'], f['kind'], spots[f['n']], runs)
        f.update(anchor=at + 1, side=side,
                 place=[r1(v) for v in spots[f['n']]['place']])
    # A blank ends where the next thing printed on its line starts.
    for f in fields:
        if f['kind'] != 'blank':
            continue
        spot = spots[f['n']]
        x0, y0, x1, y1 = spot['place']
        others = [r['place'] for r in runs if r['page'] == spot['page']] + [
            s['place'] for n, s in spots.items()
            if n != f['n'] and s['page'] == spot['page']]
        ahead = [o[0] for o in others if x0 < o[0] < x1
                 and min(o[3], y1) - max(o[1], y0) > 2]
        if ahead:
            f['place'][2] = r1(min(ahead) - 1.0)
    check_labels(fields, anchors, runs)
    with open(PWD888, encoding='utf-8') as f:
        entry = form_entry(json.load(f), pages)
    printed = bare(' '.join(wording))
    for _, title in names.PARTS:
        if bare(title) not in printed:
            raise NotMeasured('No such heading: %r' % title)
    return dict(
        format=1, version=1,
        about=('TPWD\'s plan form PWD 885-W7000 (07/08) as data, written by '
               'tool/forms/measure_pwd885.py (S14-1). Generated: change '
               'tool/forms/pwd885_fields.py, not this file. Places are '
               'left, top, right, bottom in points from the page\'s top '
               'left.'),
        form=entry,
        parts=[dict(key=k, title=t) for k, t in names.PARTS],
        items=items,
        anchors=anchors,
        fields=[{k: v for k, v in f.items() if v is not None}
                for f in fields],
        shape=dict(fields=len(fields), sha256=shape_hash(wording),
                   wording=wording))


def dump(data):
    """JSON with one anchor, field or item to a line, so a change shows as
    the lines it touches."""
    def compact(value):
        return json.dumps(value, ensure_ascii=False, separators=(',', ':'))
    lines = ['{']
    for key, value in data.items():
        if key == 'shape':
            lines.append('  "shape": {"fields":%d,"sha256":%s,"wording":['
                         % (value['fields'], compact(value['sha256'])))
            lines.append(',\n'.join('    ' + compact(w)
                                    for w in value['wording']))
            lines.append('  ]},')
        elif isinstance(value, list):
            lines.append('  %s: [' % compact(key))
            lines.append(',\n'.join('    ' + compact(v) for v in value))
            lines.append('  ],')
        else:
            lines.append('  %s: %s,' % (compact(key), compact(value)))
    lines[-1] = lines[-1][:-1]
    return '\n'.join(lines + ['}']) + '\n'


def main(argv):
    if len(argv) != 2:
        print('Usage: python3 -I tool/forms/measure_pwd885.py <folder>')
        return 64
    data = measure(argv[1])
    text = dump(data)
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)
    kinds = [f['kind'] for f in data['fields']]
    print('%d fields (%d boxes, %d blanks, %d one-point), %d anchors, %d '
          'items' % (len(kinds), kinds.count('box'), kinds.count('blank'),
                     kinds.count('hidden'), len(data['anchors']),
                     len(data['items'])))
    print('wrote %s (%d bytes)' % (os.path.relpath(OUT, ROOT),
                                   len(text.encode('utf-8'))))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
