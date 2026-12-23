"""Make filled copies of TPWD's plan form with invented answers, for hand
checks of the readers (S14-1).

Usage, from the repository root, after fetch_forms.py has filled <folder>:

    python3 -I tool/forms/fill_pwd885.py <folder> <out folder> [seed ...]

Types answers into <folder>/pwd-885.doc (which must be the file in
sources.py) through LibreOffice, which stands in for Word, and saves each
copy as `.doc`, `.docx` and `.pdf`, with its answers in `.answers.json`:
the form's field numbers to what was typed.

- `pwd885-example`: one landowner's plan, the answers below;
- `pwd885-random-<seed>`: for each whole number given, 70 boxes and 60
  blanks picked by it, two of them long enough to push the form down.

Then reads the `.doc` and the `.docx` back and exits 1 unless each has its
556 fields, every answer in its own field and nothing in any other.

Every answer is invented. Never put a real plan's in this file, and keep
<out folder> outside the repository: the copies are TPWD's form. Needs
LibreOffice (24.2 was used) and its Python bridge, `uno`.
"""

import json
import os
import random
import shutil
import subprocess
import sys
import tempfile
import time
import xml.etree.ElementTree as ElementTree
import zipfile

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import uno  # noqa: E402
from com.sun.star.beans import PropertyValue  # noqa: E402

import checked_files  # noqa: E402
import sources  # noqa: E402
import word_doc  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__))))
FORM = os.path.join(ROOT, 'app', 'assets', 'forms', 'pwd_885.json')
FORMATS = (('doc', 'MS Word 97'), ('docx', 'MS Word 2007 XML'),
           ('pdf', 'writer_pdf_Export'))
W = '{http://schemas.openxmlformats.org/wordprocessingml/2006/main}'

# An invented landowner's plan: field key to what they typed.
EXAMPLE = {
    'part1.year': '2027',
    'part1.account_number': 'R000123',
    'part1.owner_name': 'Pat Example',
    'part1.mailing_address': '100 Example Road',
    'part1.city_state_zip': 'Exampleville, TX 78000',
    'part1.phone': '555-0100',
    'part1.tract_name': 'Test Tract',
    'part1.majority_county': 'Llano',
    'part1.additional_counties': 'Burnet',
    'part2.legal_description': 'Abstract 999, Survey 9, 212.5 acres',
    'part2.location': '9 miles west of Exampleville on FM 9999',
    'part2.high_fence.no': 'X',
    'part2.total_acreage': '212.5',
    'part2.ecoregion': 'Edwards Plateau',
    'part2.native_range': 'X',
    'part2.native_range.acres': '200',
    'part3.deer': 'X',
    'part3.turkey': 'X',
    'part3.songbirds': 'x',
    'part3.reptiles': 'X',
    'part3.reptiles.list': 'Texas horned lizard',
    'part4.goals': 'More native grass and forbs, and nest boxes for '
                   'bluebirds.',
    'part5.habitat_control': 'X',
    'part5.predator_control': 'X',
    'part5.supplemental_water': 'X',
    'part5.supplemental_food': 'X',
    'part5.supplemental_shelter': 'X',
    'part5.census': 'X',
    'habitat.prescribed_burning.checked': 'X',
    'habitat.prescribed_burning.acres': '40',
    'habitat.brush_management.checked': 'X',
    'habitat.brush_management.acres': 'about 25',
    'predator.fire_ants.checked': 'X',
    'predator.feral_hogs.checked': 'X',
    'water.watering_facilities.checked': 'X',
    'water.watering_facilities.drum.number': '2',
    'water.watering_facilities.big_game_guzzler.number': '1',
    'food.food_plots.checked': 'X',
    'food.food_plots.size': '3',
    'food.feeders_minerals.checked': 'N/A',
    'shelter.nest_boxes.checked': 'X',
    'shelter.nest_boxes.cavity.number': '12',
    'shelter.nest_boxes.bat_boxes.number': '1',
    'census.spotlight.checked': 'X',
    'census.harvest_data.checked': 'X',
    'certification.date': '1/15/2027',
    'preparer.company': 'Example Wildlife Services',
}

# What the random copies draw from.
ANSWERS = [
    '40', '12.5', '1,250', '3', '25 acres', 'March 2027', 'Jan-Feb',
    'October to December', 'north pasture along the creek',
    'Eastern bluebird, wood duck', 'White-tailed deer',
    'Native grass and forb mix', 'Two troughs near the south fence',
    'Every other year', '2.4 miles', 'Ashe juniper', '6', '0.5',
    'Hand-cutting with chainsaws', 'Trap and remove when sign is seen',
    'Bermudagrass', '18 boxes', 'Oak motte by the tank', '2026',
]
LONG = ' '.join(
    'Sentence %d of a long invented answer about managing the test tract, '
    'written only to push the rest of the form down the page.' % n
    for n in range(1, 10))
LONG_FIELDS = ('part4.goals', 'habitat.prescribed_burning.additional')


def random_answers(fields, seed):
    rng = random.Random(seed)
    answers = {f['key']: 'X' if rng.random() < 0.75 else 'x' for f in
               rng.sample([f for f in fields if f['kind'] == 'box'], 70)}
    blanks = [f for f in fields if f['kind'] == 'blank'
              and f['key'] not in LONG_FIELDS]
    for f in rng.sample(blanks, 60 - len(LONG_FIELDS)):
        answers[f['key']] = rng.choice(ANSWERS)
    answers.update((key, LONG) for key in LONG_FIELDS)
    return answers


# ---------------------------------------------------------------------------
# LibreOffice


def _property(name, value):
    p = PropertyValue()
    p.Name, p.Value = name, value
    return p


def _url(path):
    return uno.systemPathToFileUrl(os.path.abspath(path))


class Office:
    """A LibreOffice of this script's own, with a new, empty profile."""

    def __enter__(self):
        self.profile = tempfile.mkdtemp(prefix='pwd885-office-')
        pipe = 'pwd885-%d' % os.getpid()
        self.process = subprocess.Popen(
            ['soffice', '--headless', '--norestore', '--nologo',
             '-env:UserInstallation=' + _url(self.profile),
             '--accept=pipe,name=%s;urp;' % pipe],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        local = uno.getComponentContext()
        resolver = local.ServiceManager.createInstanceWithContext(
            'com.sun.star.bridge.UnoUrlResolver', local)
        self.desktop = None
        for _ in range(120):
            try:
                context = resolver.resolve(
                    'uno:pipe,name=%s;urp;StarOffice.ComponentContext' % pipe)
                self.desktop = \
                    context.ServiceManager.createInstanceWithContext(
                        'com.sun.star.frame.Desktop', context)
                return self
            except Exception:  # not listening yet
                time.sleep(0.5)
        self.__exit__()
        raise SystemExit('LibreOffice did not start')

    def __exit__(self, *_):
        try:
            if self.desktop:
                self.desktop.terminate()
        except Exception:  # it closes the pipe as it goes
            pass
        try:
            self.process.wait(timeout=20)
        except subprocess.TimeoutExpired:
            self.process.kill()
        shutil.rmtree(self.profile, ignore_errors=True)


def _paragraphs(text):
    for element in text:
        if element.supportsService('com.sun.star.text.TextTable'):
            for name in element.getCellNames():
                yield from _paragraphs(element.getCellByName(name))
        else:
            yield element


def _fields(text):
    """Each form field's portions of text, in order."""
    out = []
    for paragraph in _paragraphs(text):
        inside = None
        for portion in paragraph:
            kind = portion.TextPortionType
            if kind == 'TextFieldStart':
                inside = []
                out.append(inside)
            elif kind == 'TextFieldEnd':
                inside = None
            elif kind == 'Text' and inside is not None:
                inside.append(portion)
    return out


# These two are in floating frames, which LibreOffice keeps apart from the
# text around them and lists in this order; reading back checks it.
FRAMED = (547, 2)


def numbered(document):
    """Field number to its portions."""
    flowing = _fields(document.Text)
    framed = [f for frame in document.TextFrames for f in _fields(frame.Text)]
    if len(flowing) + len(framed) != 556 or len(framed) != len(FRAMED):
        raise SystemExit('%d fields in the text and %d in frames'
                         % (len(flowing), len(framed)))
    fields = dict(zip((n for n in range(1, 557) if n not in FRAMED),
                      flowing))
    fields.update(zip(FRAMED, framed))
    return fields


def fill(office, source, answers, base):
    """Types the answers, by field number, and saves base.doc and so on."""
    document = office.desktop.loadComponentFromURL(
        _url(source), '_blank', 0, (_property('Hidden', True),))
    try:
        fields = numbered(document)
        for n in sorted(answers, reverse=True):
            first, *rest = fields[n]
            first.setString(answers[n])
            for portion in rest:
                portion.setString('')
        for extension, filter_name in FORMATS:
            document.storeToURL(_url('%s.%s' % (base, extension)),
                                (_property('FilterName', filter_name),))
    finally:
        document.close(True)


# ---------------------------------------------------------------------------
# Reading back


def read_doc(path):
    with open(path, 'rb') as f:
        document = word_doc.Document(f.read())
    return [document.text[f['sep'] + 1:f['end']] for f in document.fields()
            if f['ffdata']]


def read_docx(path):
    with zipfile.ZipFile(path) as package:
        root = ElementTree.fromstring(package.read('word/document.xml'))
    # A frame is written twice: as itself and for older readers.
    again = {id(e) for old in root.iter(
        '{http://schemas.openxmlformats.org/markup-compatibility/2006}'
        'Fallback') for e in old.iter()}
    values, reading = [], False
    for element in root.iter():
        if id(element) in again:
            continue
        if element.tag == W + 'fldChar':
            kind = element.get(W + 'fldCharType')
            if kind == 'begin' and element.find(W + 'ffData') is not None:
                values.append('')
            reading = kind == 'separate'
        elif element.tag == W + 't' and reading:
            values[-1] += element.text or ''
    return values


def problems(values, answers):
    if len(values) != 556:
        return ['%d fields, not 556' % len(values)]
    return ['field %d reads %r, not %r' % (n, value, answers.get(n, ''))
            for n, value in enumerate((v.strip() for v in values), 1)
            if value != answers.get(n, '')]


def main(argv):
    if len(argv) < 3 or not all(seed.isdigit() for seed in argv[3:]):
        print('Usage: python3 -I tool/forms/fill_pwd885.py <folder> '
              '<out folder> [seed ...]')
        return 64
    folder, out = argv[1:3]
    checked_files.read(folder, sources.PWD885_DOC)
    source = os.path.join(folder, sources.PWD885_DOC['name'])
    with open(FORM, encoding='utf-8') as f:
        fields = json.load(f)['fields']
    number = {f['key']: f['n'] for f in fields}
    copies = {'pwd885-example': EXAMPLE}
    for seed in argv[3:]:
        copies['pwd885-random-' + seed] = random_answers(fields, int(seed))
    os.makedirs(out, exist_ok=True)
    failed = False
    with Office() as office:
        for name, by_key in copies.items():
            answers = {number[key]: text for key, text in by_key.items()}
            base = os.path.join(out, name)
            fill(office, source, answers, base)
            with open(base + '.answers.json', 'w', encoding='utf-8') as f:
                json.dump({str(n): answers[n] for n in sorted(answers)}, f,
                          ensure_ascii=False, indent=1)
            for read, extension in ((read_doc, 'doc'), (read_docx, 'docx')):
                wrong = problems(read('%s.%s' % (base, extension)), answers)
                failed = failed or bool(wrong)
                print('%s.%s: %d answers%s' % (
                    name, extension, len(answers),
                    ', each read back in its field' if not wrong else
                    '; %d WRONG:\n  %s' % (len(wrong),
                                           '\n  '.join(wrong[:10]))))
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
