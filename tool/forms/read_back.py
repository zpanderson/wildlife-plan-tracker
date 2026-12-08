"""Read the app's PDF of the PWD-888 back and hold it to the reference
table (S06-11 AC7; design 6.7, "how a test proves it", step 2).

The built blank form's words are read with `pdftotext -bbox` (poppler) and
each is held to where the reference table
(`app/test/support/forms/pwd_888_reference.json`) puts it, with design
6.7's tolerances:

- a label starts within 0.5 pt across of the table's `x`;
- its baseline is within 0.25 pt of the table's `y`;
- every word of it starts within 0.75 pt of where TPWD's PDF starts it
  (the table's `words`, for a label of a measured block), or, for a label
  the table gives no `words`, of where its font's widths put it;
- the page count is the table's, every page is Letter, and no word is on a
  page that the table doesn't have ("Nothing else").

With `--filled`, the filled form's answers are read back too: each answer
line and each checked box's X, as `app/tool/write_form_pdf.dart` placed
them, must read back with the same text (an owner's name with a curly
apostrophe, a three-line answer) at its place, within the same tolerances.

pdftotext gives a word's box, not its baseline: the bottom of the box is
the baseline plus the font's descent, which `pdf` writes in the font's
descriptor as the `hhea` descender in whole thousandths of an em, so the
baseline is the box's bottom less that descent times the type's size.

Usage, from the repository root, after `dart run tool/write_form_pdf.dart
<folder>` from `app/` (a new, empty folder outside the repository):

    python3 -I tool/forms/read_back.py <folder>/pwd888-blank.pdf \\
        [--filled <folder>/pwd888-filled.pdf \\
                  <folder>/pwd888-filled.expected.json]

Prints a line per page and a summary, and every word out of tolerance,
missing or extra; exits 1 if any. Needs poppler's `pdftotext` on the path
and only the standard library.
"""

import json
import os
import subprocess
import sys
import xml.etree.ElementTree as ET

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True  # nothing is written beside the scripts
sys.path.insert(0, HERE)

import form_fonts  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
REFERENCE = os.path.join(ROOT, 'app', 'test', 'support', 'forms',
                         'pwd_888_reference.json')

LABEL_START = 0.5
BASELINE = 0.25
WORD = 0.75
# How far a word may be from where it is expected and still be taken as
# that word (and then judged): further than this, it is missing.
NEAR = 6.0

_XHTML = '{http://www.w3.org/1999/xhtml}'


def read_words(pdf):
    """The PDF's pages, each with its size and words as pdftotext reads
    them: text, xMin, yMin, xMax, yMax, from the page's top left."""
    out = subprocess.run(['pdftotext', '-bbox', pdf, '-'], check=True,
                         capture_output=True).stdout
    root = ET.fromstring(out)
    pages = []
    for page in root.iter(_XHTML + 'page'):
        words = [dict(text=w.text or '', x0=float(w.get('xMin')),
                      y0=float(w.get('yMin')), x1=float(w.get('xMax')),
                      y1=float(w.get('yMax')))
                 for w in page.iter(_XHTML + 'word')]
        pages.append(dict(width=float(page.get('width')),
                          height=float(page.get('height')), words=words))
    return pages


def expected_words(text, x, font_name, face, size, starts=None):
    """The words of a line set at `x`, each with where it should start:
    `starts` (TPWD's, from the table) when given for every word, else
    where the font's widths put it."""
    font = form_fonts.font(font_name, face)
    out, at = [], 0
    for word in text.split():
        at = text.index(word, at)
        out.append(dict(text=word, x=x + font.width(text[:at], size)))
        at += len(word)
    basis = 'widths'
    if starts and len(starts) == len(out):
        for w, s in zip(out, starts):
            w['x'] = s
        basis = 'TPWD'
    return out, basis


def baseline(word, font_name, face, size):
    """Where pdftotext's box for `word` puts its baseline."""
    return word['y1'] + form_fonts.font(font_name, face).pdf_descent() * size


class Check:
    """What was read back, and what failed."""

    def __init__(self):
        self.failures = []
        self.worst = dict(start=0.0, baseline=0.0, word=0.0)
        self.words = 0
        self.lines = 0

    def fail(self, message):
        self.failures.append(message)

    def note(self, kind, value):
        self.worst[kind] = max(self.worst[kind], abs(value))


def line_end(line):
    """Where a line's text ends across the page, by its font's widths."""
    return line['x'] + form_fonts.font(line['font'], line['face']).width(
        line['text'], line['size'])


def page_words(lines):
    """The words of a page's `lines` as pdftotext should read them, each
    with where it starts, its line and whether it starts the line.

    A line whose text runs on into the next one's with no space between (a
    label, then a label starting with a period) reads back as one word at
    the join: "management" and "." read as "management.". Such a word
    carries the next line (`joined`) and how far into the word it starts
    (`joined_at`)."""
    words = []
    for line in lines:
        expect, basis = expected_words(line['text'], line['x'], line['font'],
                                       line['face'], line['size'],
                                       line.get('words'))
        ws = [dict(text=w['text'], x=w['x'], line=line, basis=basis,
                   first=(k == 0), joined=None, joined_at=0.0)
              for k, w in enumerate(expect)]
        if not ws:
            continue
        prev = words[-1] if words else None
        if prev and prev['joined'] is None and \
                not prev['line']['text'][-1:].isspace() and \
                not line['text'][:1].isspace() and \
                abs(prev['line']['y'] - line['y']) < 0.01 and \
                abs(line_end(prev['line']) - line['x']) < 0.5:
            prev['joined'] = line
            prev['joined_at'] = form_fonts.font(
                prev['line']['font'], prev['line']['face']).width(
                    prev['text'], prev['line']['size'])
            prev['text'] += ws[0]['text']
            ws = ws[1:]
        words.extend(ws)
    return words


def judge_words(check, page_no, words, used, expected):
    """Finds each of the `expected` words among the page's `words`
    (pdftotext's) and judges it; `used` collects the words found."""
    check.lines += len({id(w['line']) for w in expected})
    for want in expected:
        line = want['line']
        where = line['where']
        best = None
        for i, w in enumerate(words):
            if i in used or w['text'] != want['text']:
                continue
            dy = baseline(w, line['font'], line['face'], line['size']) - \
                line['y']
            d = abs(w['x0'] - want['x']) + abs(dy)
            if d < NEAR and (best is None or d < best[0]):
                best = (d, i, dy)
        if best is None:
            check.fail('page %d %s: "%s" (of "%s") not read back near '
                       '%.2f, %.2f' % (page_no, where, want['text'],
                                       line['text'], want['x'], line['y']))
            continue
        _, i, dy = best
        used.add(i)
        check.words += 1
        dx = words[i]['x0'] - want['x']
        check.note('baseline', dy)
        check.note('word', dx)
        if abs(dy) > BASELINE + 1e-9:
            check.fail('page %d %s: "%s" baseline %.3f pt off (%s)'
                       % (page_no, where, want['text'], dy, line['text']))
        if abs(dx) > WORD + 1e-9:
            check.fail('page %d %s: "%s" of "%s" %.3f pt off (%s)'
                       % (page_no, where, want['text'], line['text'], dx,
                          want['basis']))
        starts = []
        if want['first']:
            starts.append((line, words[i]['x0']))
        if want['joined'] is not None:
            starts.append((want['joined'], words[i]['x0'] + want['joined_at']))
        for which, x in starts:
            start = x - which['x']
            check.note('start', start)
            if abs(start) > LABEL_START + 1e-9:
                check.fail('page %d %s: "%s" starts %.3f pt off'
                           % (page_no, which['where'], which['text'], start))


def reference_lines(page):
    """The table's lines of text on a page: labels and TPWD's footer."""
    lines = []
    for item in page['items']:
        if 'text' not in item:
            continue
        line = dict(text=item['text'], y=item['y'], font=item['font'],
                    face=item['face'], size=item['size'],
                    words=item.get('words'), where='block ' + item['block'])
        if item.get('pageNumber'):
            width = form_fonts.font(item['font'], item['face']).width(
                item['text'], item['size'])
            line['x'] = item['center'] - width / 2
        else:
            line['x'] = item['x']
        lines.append(line)
    return lines


def check_blank(pdf, reference):
    """The blank form against the reference table."""
    pages = read_words(pdf)
    check = Check()
    ref_pages = reference['pages']
    if len(pages) != len(ref_pages):
        check.fail('%d pages; the table has %d' % (len(pages),
                                                    len(ref_pages)))
    for n, page in enumerate(pages, 1):
        if (page['width'], page['height']) != (612.0, 792.0):
            check.fail('page %d is %.2f by %.2f, not Letter'
                       % (n, page['width'], page['height']))
        before = (check.lines, check.words, len(check.failures))
        used = set()
        if n <= len(ref_pages):
            judge_words(check, n, page['words'], used,
                        page_words(reference_lines(ref_pages[n - 1])))
        for i, w in enumerate(page['words']):
            if i not in used:
                check.fail('page %d: "%s" at %.2f, %.2f is no label of the '
                           'table' % (n, w['text'], w['x0'], w['y1']))
        print('page %d: %d lines, %d words read back, %d problems'
              % (n, check.lines - before[0], check.words - before[1],
                 len(check.failures) - before[2]))
    print('blank form: %d pages (the table has %d); %d lines, %d words; '
          'worst label start %.3f pt (limit %.2f), baseline %.3f pt (limit '
          '%.2f), word %.3f pt (limit %.2f)'
          % (len(pages), len(ref_pages), check.lines, check.words,
             check.worst['start'], LABEL_START, check.worst['baseline'],
             BASELINE, check.worst['word'], WORD))
    return check


def check_filled(pdf, expected):
    """The filled form's answer lines and checked boxes, each read back
    with its text at its place."""
    pages = read_words(pdf)
    check = Check()
    used = {n: set() for n in range(1, len(pages) + 1)}
    for item in expected['lines']:
        n = item['page']
        line = dict(item, where=item['field'])
        before = len(check.failures)
        found = set(used[n])
        judge_words(check, n, pages[n - 1]['words'], used[n],
                    page_words([line]))
        read = ' '.join(pages[n - 1]['words'][i]['text']
                        for i in sorted(used[n] - found))
        print('page %d %s (%s): "%s" read back as "%s"%s'
              % (n, item['field'], item['role'], item['text'], read,
                 '' if len(check.failures) == before else ' (FAIL)'))
    print('filled form: %d answer lines and marks, %d words; worst start '
          '%.3f pt, baseline %.3f pt, word %.3f pt'
          % (check.lines, check.words, check.worst['start'],
             check.worst['baseline'], check.worst['word']))
    return check


def main(argv):
    args = argv[1:]
    filled = None
    if '--filled' in args:
        i = args.index('--filled')
        filled = args[i + 1:i + 3]
        args = args[:i] + args[i + 3:]
        if len(filled) != 2:
            print(__doc__)
            return 64
    if len(args) != 1:
        print(__doc__)
        return 64
    with open(REFERENCE, encoding='utf-8') as f:
        reference = json.load(f)
    checks = [check_blank(args[0], reference)]
    if filled:
        with open(filled[1], encoding='utf-8') as f:
            expected = json.load(f)
        checks.append(check_filled(filled[0], expected))
    failures = [m for c in checks for m in c.failures]
    for message in failures:
        print('FAIL ' + message)
    print('%s: %d problems' % ('FAIL' if failures else 'PASS',
                               len(failures)))
    return 1 if failures else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
