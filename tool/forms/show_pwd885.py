"""Draw app/assets/forms/pwd_885.json over TPWD's own pages, to check it by
eye (S14-1).

Usage, from the repository root:

    python3 -I tool/forms/show_pwd885.py <folder> <out folder>

Writes `pwd-885-page-<n>.png` for each page of <folder>/pwd-885.pdf (which
must be the file in sources.py): every anchor outlined in green, every box
in blue and every blank in orange at its place, each joined to its anchor
by a line, with its number, its label and, after an arrow, what it fills
or is shown beside. A blank's label is drawn on its place, a box's under
it. Needs Pillow and poppler's pdftoppm.
"""

import json
import os
import subprocess
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import checked_files  # noqa: E402
import sources  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__))))
FORM = os.path.join(ROOT, 'app', 'assets', 'forms', 'pwd_885.json')
FONT = os.path.join(ROOT, 'app', 'assets', 'fonts',
                    'LiberationSans-Regular.ttf')
SCALE = 3.0
GREEN, BLUE, ORANGE, RED = '#1a9641', '#2060ff', '#e07000', '#c00000'


def target_text(target):
    if not target:
        return ''
    words = target.get('fill') or [target['beside']]
    text = ' → ' + ', '.join(w.split('.')[-1] for w in words)
    if words == ['practice.catalogKey']:
        text = ' → ticks the practice'
    for key in ('option', 'unit'):
        if key in target:
            text += ' = ' + target[key]
    if target.get('unitOnForm') is False:
        text += '?'
    if 'catalogKeys' in target:
        text += ' (some)'
    return text


def main(argv):
    if len(argv) != 3:
        print('Usage: python3 -I tool/forms/show_pwd885.py <folder> <out>')
        return 64
    folder, out = argv[1:]
    os.makedirs(out, exist_ok=True)
    checked_files.read(folder, sources.PWD885_PDF)
    with open(FORM, encoding='utf-8') as f:
        form = json.load(f)
    stem = os.path.join(out, 'pwd-885-page')
    subprocess.run(['pdftoppm', '-r', str(int(72 * SCALE)), '-png',
                    os.path.join(folder, sources.PWD885_PDF['name']), stem],
                   check=True)
    font = ImageFont.truetype(FONT, 15)
    anchors = {a['id']: a for a in form['anchors']}
    for page in range(1, form['form']['pages'] + 1):
        path = '%s-%02d.png' % (stem, page)
        image = Image.open(path).convert('L').point(
            lambda v: 128 + v // 2).convert('RGB')
        draw = ImageDraw.Draw(image)

        def scaled(place):
            return [v * SCALE for v in place]
        for a in form['anchors']:
            if a['page'] == page:
                draw.rectangle(scaled(a['place']), outline=GREEN)
        for f in form['fields']:
            if 'anchor' not in f or anchors[f['anchor']]['page'] != page:
                continue
            box = scaled(f['place'])
            to = scaled(anchors[f['anchor']]['place'])
            color = BLUE if f['kind'] == 'box' else ORANGE
            draw.rectangle(box, outline=color, width=2)
            start, end = {
                'left': ((box[2], (box[1] + box[3]) / 2),
                         (to[0], (to[1] + to[3]) / 2)),
                'right': ((box[0], (box[1] + box[3]) / 2),
                          (to[2], (to[1] + to[3]) / 2)),
                'under': ((box[0] + 9, box[1]), (to[0] + 9, to[3])),
                'over': ((box[0] + 30, box[3]), (to[0] + 9, to[1])),
            }[f['side']]
            draw.line([start, end], fill=color, width=2)
            text = '%d %s%s' % (f['n'], f['label'], target_text(
                f.get('target')))
            at = (box[0], box[3] + 1) if f['kind'] == 'box' else (
                box[0] + 6, box[1] + 9)
            draw.text(at, text, font=font, fill=RED)
        image.save(path)
        print('wrote %s' % path)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
