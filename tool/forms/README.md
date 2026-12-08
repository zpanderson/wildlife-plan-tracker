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

`app/assets/forms/pwd_888.json`'s `parts` (S06-2) are hand-written from the
measured file's list of fields; a test holds each field to its place among
the Word file's 476 fields.

## Requirements

- Python 3.13 (3.10 or later should do; the scripts were run with 3.13).
- The standard library only, for what is built so far: the fetch, the hash
  check and the reader of the Word file's structure, fields and logo.
- `requirements.txt` pins the packages the later steps use (reading
  TPWD's PDF of the PWD-885, S06-17 AC2, AC3, AC5). Install them in a
  virtual environment outside the repository:

  ```
  python3 -m venv /tmp/forms-venv
  /tmp/forms-venv/bin/pip install -r tool/forms/requirements.txt
  ```

## Running

From the repository root, with a new, empty folder **outside** the
repository for TPWD's files (they are untrusted data). Run Python with `-I`
(isolated: no environment variables, no current folder on the path):

```
python3 -I tool/forms/fetch_forms.py /tmp/tpwd-forms
python3 -I tool/forms/measure_pwd888.py /tmp/tpwd-forms
git diff --stat docs/design/data/forms app/assets/forms
```

On an unchanged form the last command shows no change: the output depends
only on the Word file's bytes.

- `fetch_forms.py` downloads the three files of `sources.py` from
  tpwd.texas.gov (redirects refused, at most 5 MB each) and keeps each only
  if its size and SHA-256 are the ones in `sources.py`. A file that differs
  is refused and the script exits with status 1. A new revision of the form
  is a new measurement, decided by a person (D49): update `sources.py` only
  then.
- `measure_pwd888.py` refuses a `pwd-888.doc` whose SHA-256 isn't the one in
  `sources.py`, and a logo whose SHA-256 isn't `sources.LOGO_SHA256`.

## The files

| File | What it is |
| --- | --- |
| `sources.py` | TPWD's three files: address, size, SHA-256, retrieved date; the logo's SHA-256 |
| `fetch_forms.py` | The fetch and the hash check |
| `checked_files.py` | Reads a fetched file, refusing it unless its hash matches |
| `word_doc.py` | A reader of a Word 97-2003 `.doc` from its bytes ([MS-CFB], [MS-DOC]): the compound file, the piece table, paragraph, row and character properties (styles included, and rows whose properties are in the Data stream), the section's page, the font table, form fields and their FFData, the PNG in the Data stream and the page count Word stored |
| `form_structure.py` | The form as blocks (each table row, each paragraph outside a table) and its fields as boxes, blanks and one-point fields |
| `measure_pwd888.py` | Writes the measured file and the logo |

## The measured file

`docs/design/data/forms/pwd-888-measured.json` holds, so far:

- `source`: the Word file's address, SHA-256, size and retrieved date;
- `structure`: the page (Letter, 1-inch margins, footer half an inch from
  the foot), Word's stored page count (9), 13 tables, 288 rows, 40
  paragraphs outside tables, the 9 rows whose properties are in the Data
  stream, the six page-break characters in four rows, and the fields (476:
  280 boxes, 167 blanks, 29 one-point fields);
- `logo`: the PNG's SHA-256, size, pixels, place in the Data stream and the
  size Word places it at (47.2 pt square);
- `blocks`: the form from top to bottom, each with its text as printed
  (`[n]` a box, `{n}` a blank, `<n>` a one-point field, ` | ` a cell's end,
  `\f` a page-break character), its table, row height rule and minimum,
  whether it can't split, keeps with the next, and its fields;
- `fields`: the 476 fields in document order, numbered 1 to 476, each with
  its kind, block, font, size, bold, the printed text before and after it
  in its block, and the text Word's status bar shows for it.

Still to come (S06-17 AC2, AC3, AC5 to AC7): each block's measured height
and what is drawn in it, from TPWD's PDF of the PWD-885, the `computed`
rows, the LibreOffice cross-check and the Dart generator of the form file's
`layout`.
