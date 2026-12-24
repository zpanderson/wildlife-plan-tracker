# TPWD's form PWD-888, measured (S06-17)

Scripts that measure TPWD's Wildlife Management Annual Report form
(PWD 888-W7000, revision 07/08) for the app's copy of its pages (D49, O62).
They are Python, **run by hand** when the form's revision changes, and never
in CI, in `flutter test` or in the app (O65). The tests read only what they
commit.

TPWD's files are fetched by address and checked by SHA-256; they are never
committed (O61). What is committed is what is taken from them:

| Output | Written by |
| --- | --- |
| `docs/design/data/forms/pwd-888-measured.json` | `measure_pwd888.py` |
| `app/assets/forms/pwd_888_logo.png` (TPWD's logo, byte for byte) | `measure_pwd888.py` |
| `app/assets/forms/pwd_888.json`'s `layout` | `app/tool/generate_form_layout.dart` (Dart) |
| `app/test/support/forms/pwd_888_reference.json` (the blank form, page by page) | `app/tool/generate_form_layout.dart` |

`app/assets/forms/pwd_888.json`'s `parts` (S06-2) are hand-written from the
measured file's list of fields; a test holds each field to its place among
the Word file's 476 fields, and the generator ties each box and blank the
page draws to its key by that place.

## Requirements

- Python 3.13 (3.10 or later should do; the scripts were run with 3.13.18).
- `pdfminer.six` 20260107, pinned in `requirements.txt`, which reads TPWD's
  PDF of the PWD-885 (its characters, rules, boxes and shading). Everything
  else is the standard library. Install it in a virtual environment
  outside the repository:

  ```
  python3 -m venv /tmp/forms-venv
  /tmp/forms-venv/bin/pip install -r tool/forms/requirements.txt
  ```

  and run the scripts with `/tmp/forms-venv/bin/python3 -I` in place of
  `python3 -I` below.
- For the cross-check with LibreOffice (S06-17 AC5): LibreOffice (24.2.7
  was used), only to make a PDF to compare with; it is the source of no
  number.
- For the generator: Flutter (`dart run`, from `app/`).

## Running

From the repository root, with a new, empty folder **outside** the
repository for TPWD's files (they are untrusted data). Run Python with `-I`
(isolated: no environment variables, no current folder on the path):

```
python3 -I tool/forms/fetch_forms.py /tmp/tpwd-forms
python3 -I tool/forms/measure_pwd888.py /tmp/tpwd-forms
(cd app && dart run tool/generate_form_layout.dart)
git diff --stat docs/design/data/forms app/assets/forms app/test/support/forms
```

On an unchanged form the last command shows no change: the output depends
only on the three files' bytes. `measure_pwd888.py` takes about ten
seconds.

The cross-check with LibreOffice's PDF of the PWD-888 (S06-17 AC5):

```
soffice --headless -env:UserInstallation=file:///tmp/lo-profile \
    --convert-to pdf --outdir /tmp/lo-pdf /tmp/tpwd-forms/pwd-888.doc
python3 -I tool/forms/check_libreoffice.py /tmp/tpwd-forms /tmp/lo-pdf/pwd-888.pdf
```

It prints each label, LibreOffice's start for it and the difference, and
exits 1 when a label with no box before it is more than 0.5 pt off; the
differences it finds and why are in S06-17's handoff.

- `fetch_forms.py` downloads the three files of `sources.py` from
  tpwd.texas.gov (redirects refused, at most 5 MB each) and keeps each only
  if its size and SHA-256 are the ones in `sources.py`. A file that differs
  is refused and the script exits with status 1. A new revision of the form
  is a new measurement, decided by a person (D49): update `sources.py` only
  then.
- `measure_pwd888.py` refuses any of the three files whose SHA-256 isn't
  the one in `sources.py`, and a logo whose SHA-256 isn't
  `sources.LOGO_SHA256`, and stops, writing nothing, if any block can't be
  measured (a label, box or blank not found on the PDF, or something printed
  that no label accounts for).

## How the page is measured (design 5.7 and 6.4)

1. **Which blocks the two forms share.** Each block (a table row, or a
   paragraph outside a table) of each Word file gets a signature: its
   cells' edges, padding, alignment, borders and merging, its table's
   borders, whether it floats, its minimum height, whether it can split
   and whether it is its table's first or last row; and each paragraph's
   format and what it prints, character by character with font, size, bold
   and italic, fields by kind. A PWD-888 block whose signature equals a
   PWD-885 block's, in order, is `measured`; every other block is
   `computed`.
2. **Where each PWD-885 block is on TPWD's PDF.** A row of a table with a
   side border takes its top and bottom from where the border's segments
   meet (Word draws them row by row), chosen so each row holds its
   characters and is nearest the height rule. Any other block is placed by
   its characters' baselines, or by its mark, which the PDF prints as a
   space. A block ends where the next one starts.
3. **What each block draws**, read on the PDF inside the block: labels
   (text from the PWD-888's Word file; start and baseline from the PDF),
   blanks (where the first en space of the answer is), boxes (their four
   edges), rules, side borders, shaded bands, drawn lines and the logo,
   each with what it holds to: its cell's vertical alignment for text,
   blanks and boxes; its place in the block for rules and bands. An
   upright rule whose top end is in the block's top half and whose bottom
   end is in its bottom half holds `stretch` (S06-19): when the row grows,
   each end keeps its distance from its edge of the block, so the form's
   border doesn't open. A band that runs the block's height is `stretch`
   too; any other rule or band holds to the `top` or the `bottom` by where
   its middle is. A side border always stretches and carries no hold.
4. **How much room a blank has** (`room`, S06-19; design 6.4 and 6.7):
   the height its answer may take before Word makes the row taller. By
   the height rule's model of the row (`word_model.layout_row` and
   `blank_room`), it is the row's inner height (its stated minimum or its
   tallest cell, without its borders) less the rest of the blank's cell:
   the cell's content and padding, less the blank's own line, which is
   one line of the blank's type (1.15 times its size). For a `measured`
   block that takes height, the room is moved by the block's height on
   TPWD's PDF less the model's (`measure_blocks.measured_room`); a
   `computed` block and a floating row keep the model's. It is never less
   than one line of the blank's type. It is a height, in points: the app
   divides it by the blank's own pitch.
5. **The computed blocks** are laid out by the height rule
   (`word_model.py`): Word's widths at the nominal size rounded to its
   printer grid, lines 1.15 times the type size, rows as tall as their
   minimum or their content plus their top border. The measured file
   records how far the rule is from every measured block.
6. **Two checks** are recorded in the measured file: the PWD-885's 380
   blocks, flowed by design 6.7's rules (`flow.py`), give TPWD's ten pages
   with every block on its page at its top; and the height rule's distance
   from the measured blocks.

## The files

| File | What it is |
| --- | --- |
| `sources.py` | TPWD's three files: address, size, SHA-256, retrieved date; the logo's SHA-256 |
| `fetch_forms.py` | The fetch and the hash check |
| `checked_files.py` | Reads a fetched file, refusing it unless its hash matches |
| `word_doc.py` | A reader of a Word 97-2003 `.doc` from its bytes ([MS-CFB], [MS-DOC]): the compound file, the piece table, paragraph, row and character properties (styles included, and rows whose properties are in the Data stream), the section's page, the font table, form fields and their FFData, the PNG in the Data stream and the page count Word stored |
| `form_structure.py` | The form as blocks (each table row, each paragraph outside a table) and its fields as boxes, blanks and one-point fields |
| `word_model.py` | Paragraph and row formats from the Word file, and the height rule for blocks no page of TPWD's shows |
| `pdf_page.py` | A PDF's pages as characters, filled shapes, drawn lines and pictures (pdfminer.six) |
| `measure_page.py` | Which blocks the two forms share, and where each PWD-885 block is on TPWD's PDF |
| `measure_blocks.py` | What each PWD-888 block draws: measured, or by the height rule |
| `flow.py` | Design 6.7's rules for where a page ends, to check them on the PWD-885 |
| `measure_pwd888.py` | Writes the measured file and the logo |
| `check_libreoffice.py` | The cross-check with LibreOffice's PDF (AC5) |
| `pwd885_fields.py` | The PWD-885's names, written by hand: parts, and each field's key, label and what it fills (S14-1) |
| `measure_pwd885.py` | Writes `app/assets/forms/pwd_885.json` |
| `show_pwd885.py` | Draws that file over TPWD's pages, to check by eye |
| `fill_pwd885.py` | Makes filled copies of the PWD-885 with invented answers |
| `form_fonts.py` | The app's bundled fonts, read from their own tables: the app's mapping of Word's type to a file, widths and the descent `pdf` writes (S06-11) |
| `read_back.py` | Reads the app's PDF back with `pdftotext -bbox` and holds it to the reference table (S06-11 AC7) |
| `overlay.py` | Lays each page of the app's PDF over the reference page in two colors (S06-11 AC8) |

## The plan form, PWD-885 (S14-1)

`app/assets/forms/pwd_885.json` is TPWD's plan form as data, for the app's
readers of a filled one (`docs/design/plan-reading.md` 6.3). It is
generated: to change a name or what a field fills, edit
`pwd885_fields.py` and run, from the repository root, after
`fetch_forms.py`:

```
(cd app && dart run tool/read_pdf_characters.dart /tmp/tpwd-forms/pwd-885.pdf)
python3 -I tool/forms/measure_pwd885.py /tmp/tpwd-forms
python3 -I tool/forms/show_pwd885.py /tmp/tpwd-forms /tmp/pwd885-pages
git diff --stat app/assets/forms/pwd_885.json
```

On unchanged files and names the last command shows no change. The first
reads the PDF's characters with PDFium, as the app does. Look at every
picture `show_pwd885.py` writes after a change. What the file holds:

- `anchors`: every printed run of the form's wording but the footer, its
  rectangle the smallest around its letters. All places are left, top,
  right, bottom in points from the page's top left.
- `fields`: the 556 in the Word file's order. A box's place is its outer
  edges; a blank's is its line of type (Arial's ascent and descent), from
  where an answer starts to where its room ends. `side` is where the field
  is from its anchor: `left`, `right`, `under`, or `over` for the four whose
  label is printed below the line. Part VIII's keys and labels are
  `pwd_888.json`'s: its field n is the PWD-888's field n - 74.
- `target`: what an answer fills (`fill`, a table and column; `option`, what
  a tick stands for; an amount's `unit`, with `unitOnForm` false where the
  form doesn't say it), or that it is only shown `beside` a practice as its
  `dates`, `notes` or `words`. `catalogKeys` narrows an item's practices. No
  target: the app has no field for it.
- `shape`: the wording before each field and after the last, and the
  SHA-256 of those with only letters a to z and digits, lowercase, joined
  with `|`.

For hand checks of the readers, `fill_pwd885.py` types invented answers
into TPWD's Word file through LibreOffice (which stands in for Word) and
saves each copy as `.doc`, `.docx` and PDF with its answers beside it, then
reads the two Word files back:

```
python3 -I tool/forms/fill_pwd885.py /tmp/tpwd-forms /tmp/pwd885-filled 1 2
```

## Checking the app's PDF (S06-11 AC7, AC8)

QA's manual checks of the app's print of the form (design 6.7, "how a
test proves it", steps 2 and 3). They need poppler's `pdftotext` and
`pdftoppm`, and Pillow for the pictures; nothing else outside the standard
library. From `app/`, with a new, empty
folder outside the repository:

```
dart run tool/write_form_pdf.dart /tmp/pwd888-pdf
```

writes the blank form (`pwd888-blank.pdf`), a filled one
(`pwd888-filled.pdf`: an owner's name with a curly apostrophe, checked
boxes, a three-line answer) and where the layout put each answer
(`pwd888-filled.expected.json`), by the app's own renderer. Then, from the
repository root:

```
python3 -I tool/forms/read_back.py /tmp/pwd888-pdf/pwd888-blank.pdf \
    --filled /tmp/pwd888-pdf/pwd888-filled.pdf \
             /tmp/pwd888-pdf/pwd888-filled.expected.json
python3 -I tool/forms/overlay.py /tmp/pwd888-pdf/pwd888-blank.pdf \
    /tmp/pwd888-overlay
pdffonts /tmp/pwd888-pdf/pwd888-blank.pdf
pdfinfo /tmp/pwd888-pdf/pwd888-blank.pdf
```

`pdffonts` lists the five Liberation fonts as "CID TrueType", embedded,
"sub yes": each is named by a subset tag and its PostScript name
(`ABCDEF+LiberationSans`, S06-11 AC2, AC7). `pdfinfo` shows the four
properties of "Texts and labels".

- `read_back.py` holds every word of the blank form to the reference
  table (`app/test/support/forms/pwd_888_reference.json`) with design
  6.7's tolerances: a label's start within 0.5 pt across, its baseline
  within 0.25 pt, each word within 0.75 pt of where TPWD's PDF starts it
  (the table's `words`) or, for a label without them, of where its font's
  widths put it. It also checks the page count, Letter pages and that no
  word is on a page the table doesn't have. pdftotext gives a word's box,
  not its baseline: the box's bottom less the descent `pdf` writes for the
  font (the `hhea` descender in whole thousandths of an em) times the size.
  Two labels that touch with no space between ("Grazing management" and
  ". Check …") read back as one word, and are judged as one. With
  `--filled`, each answer line and X reads back with its text at its
  place. It prints a line per page and exits 1 on any problem.
- `overlay.py` writes `overlay-page-<n>.png` for each page: red is ink
  only in the app's PDF, blue only on the reference page, black on both.
  The reference page is drawn from the table in the app's own fonts, each
  measured label's words at TPWD's starts; both pages are drawn four times
  larger and reduced alike, so a thin rule is the same gray on both and a
  color is a difference of place. Counting pixels is not a test (design
  6.7): the pictures are for the eye.

## The measured file

`docs/design/data/forms/pwd-888-measured.json` holds:

- `source` and `measuredOn`: the PWD-888 Word file and the two PWD-885 files,
  with addresses, SHA-256s, sizes and retrieved dates;
- `structure`: the page (Letter, 1-inch margins, footer half an inch from
  the foot), Word's stored page count (9), 13 tables, 288 rows, 40
  paragraphs outside tables, the 9 rows whose properties are in the Data
  stream, the six page-break characters in four rows, and the fields (476:
  280 boxes, 167 blanks, 29 one-point fields);
- `logo`: the PNG's SHA-256, size, pixels, place in the Data stream and the
  size Word places it at (47.2 pt square);
- `page` and `footer`: the text area (72 to 720 pt down) and TPWD's footer
  (the form's number, the page number in Times New Roman centered on 306
  pt, and a period);
- `checks`: the two checks above;
- `blocks`: the form from top to bottom, each with its text as printed
  (`[n]` a box, `{n}` a blank, `<n>` a one-point field, ` | ` a cell's end,
  `\f` a page-break character), its table, row height rule and minimum,
  whether it can't split, keeps with the next, its fields, and: `basis`
  (`measured` or `computed`), `from` (the PWD-885 block, PDF page and top
  it was measured on), `height`, `startsPage`, `canSplit`, `floating` (a
  row Word positions beside the paragraph after it, which takes no height),
  `spaceBefore` (dropped at the top of a page) and `draw`, what it draws,
  each placed from the block's top left: `text`, `blank` and `box` by the
  Word field's number, `rule`, `side`, `vrule`, `band` and `logo`, each
  with its `hold` (`top`, `center`, `bottom` or `stretch`; a side has
  none), each blank with its `room` (step 4), and each label of more than
  one word in a measured block with `words`: where TPWD's PDF starts each
  of its words (S06-10 AC2 holds the app's words to them; the generator
  writes them into the reference table only, not the form file);
- `fields`: the 476 fields in document order, numbered 1 to 476, each with
  its kind, block, font, size, bold, the printed text before and after it
  in its block, and the text Word's status bar shows for it.
