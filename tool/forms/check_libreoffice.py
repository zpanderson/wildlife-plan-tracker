"""Cross-check where the measured file's labels start across the page with
LibreOffice's PDF of the PWD-888 (S06-17 AC5; design 5.7 and 6.4).

LibreOffice's PDF is the source of no number: it sets rows closer than Word
and breaks pages elsewhere, and its boxes are narrower than Word's, so a
label after a box starts 1.6 to 2.3 pt further left. What it can check is
where a label starts on a line with no box before it: within 0.5 pt of the
measured file.

Usage, from the repository root:

    soffice --headless -env:UserInstallation=file://<profile folder> \\
        --convert-to pdf --outdir <out folder> <folder>/pwd-888.doc
    python3 -I tool/forms/check_libreoffice.py <folder> <out folder>/pwd-888.pdf

<folder> holds TPWD's files (fetch_forms.py); the Word file is refused
unless its SHA-256 is the one in sources.py. Prints each label checked, the
difference, and a summary; exits 1 if any label with no box before it is
more than 0.5 pt from LibreOffice's.
"""

import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True  # nothing is written beside the scripts
sys.path.insert(0, HERE)

import checked_files  # noqa: E402
import pdf_page  # noqa: E402
import sources  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
MEASURED = os.path.join(ROOT, 'docs', 'design', 'data', 'forms',
                        'pwd-888-measured.json')
TOLERANCE = 0.5


def _squash(text):
    return ''.join(text.split())


def lo_runs(pages):
    """LibreOffice's text as runs: the characters of one line in one font,
    with no gap wider than a space between them, in page and line order."""
    runs = []
    for pi, page in enumerate(pages):
        lines = {}
        for c in page['chars']:
            lines.setdefault(round(c['y'], 1), []).append(c)
        for y in sorted(lines):
            cs = sorted(lines[y], key=lambda c: c['x'])
            cur = None
            for c in cs:
                if cur and c['font'] == cur['font'] and \
                        c['x'] - cur['x1'] < 1.0:
                    cur['text'] += c['t']
                    cur['x1'] = c['x1']
                    if cur['start'] is None and c['t'].strip():
                        cur['start'] = c['x']
                    continue
                cur = dict(page=pi, y=y, font=c['font'], text=c['t'],
                           x1=c['x1'],
                           start=c['x'] if c['t'].strip() else None)
                runs.append(cur)
    for r in runs:
        r['squashed'] = _squash(r['text'].replace(' ', ''))
    return [r for r in runs if r['squashed']]


def labels(measured):
    """Each label of the measured file, in order, with whether a box comes
    before it on its line."""
    out = []
    for b in measured['blocks']:
        boxes = [d for d in b['draw'] if 'box' in d]
        for d in b['draw']:
            if 'text' not in d:
                continue
            boxed = any(bx['x'] < d['x'] and
                        abs(bx['y'] + bx['height'] - 2.3 - d['y']) < 1.5
                        for bx in boxes)
            out.append(dict(block=b['n'], basis=b['basis'], text=d['text'],
                            x=d['x'], boxBefore=boxed))
    return out


def match(labels_, runs):
    """Each label's run in LibreOffice's text: the next run, in order, that
    starts with the label's characters."""
    pointer = 0
    for lab in labels_:
        want = _squash(lab['text'])
        found = None
        for j in range(pointer, min(len(runs), pointer + 80)):
            r = runs[j]
            if r['squashed'].startswith(want[:24]) and r['start'] is not None:
                found = j
                break
        if found is None:
            # Within a row LibreOffice may list a later cell's line first,
            # and its pages end elsewhere: the nearest run, in order.
            near = [j for j, r in enumerate(runs)
                    if r['squashed'].startswith(want[:24])
                    and r['start'] is not None]
            if near:
                found = min(near, key=lambda j: abs(j - pointer))
        lab['lo'] = None
        if found is not None:
            lab['lo'] = runs[found]['start']
            lab['loPage'] = runs[found]['page'] + 1
            pointer = found + 1
    return labels_


def main(argv):
    if len(argv) != 3:
        print(__doc__.strip().splitlines()[0])
        print('Usage: python3 -I tool/forms/check_libreoffice.py <folder> '
              '<libreoffice pdf>')
        return 64
    checked_files.read(argv[1], sources.PWD888_DOC)
    with open(MEASURED, encoding='utf-8') as f:
        measured = json.load(f)
    runs = lo_runs(pdf_page.read(argv[2]))
    checked = match(labels(measured), runs)
    over = []
    summary = {}
    for lab in checked:
        if lab['boxBefore']:
            status = 'box before'
        elif lab['lo'] is None:
            status = 'not found'
        else:
            d = lab['lo'] - lab['x']
            lab['d'] = d
            status = 'ok' if abs(d) <= TOLERANCE else 'over'
            if status == 'over':
                over.append(lab)
        key = (lab['basis'], status)
        summary[key] = summary.get(key, 0) + 1
        print('%-9s %-10s block %3d x %7.2f lo %7s %s %r' % (
            lab['basis'], status, lab['block'], lab['x'],
            '%.2f' % lab['lo'] if lab['lo'] is not None else '-',
            '%+.2f' % lab['d'] if 'd' in lab else '     ', lab['text'][:50]))
    diffs = sorted(abs(lab['d']) for lab in checked if 'd' in lab)
    print()
    for key in sorted(summary):
        print('%-9s %-10s %d' % (key[0], key[1], summary[key]))
    if diffs:
        print('labels with no box before them: %d; difference median %.2f, '
              'max %.2f pt' % (len(diffs), diffs[len(diffs) // 2],
                               diffs[-1]))
    for lab in over:
        print('OVER 0.5 pt: block %d %r: measured %.2f, LibreOffice %.2f'
              % (lab['block'], lab['text'], lab['x'], lab['lo']))
    return 1 if over else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
