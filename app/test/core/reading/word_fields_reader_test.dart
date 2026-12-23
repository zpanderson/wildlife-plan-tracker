import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_document.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/word_fields.dart';
import 'package:wildlife_plan_tracker/core/reading/word/docx_text.dart';
import 'package:wildlife_plan_tracker/core/reading/word/field_scan.dart';
import 'package:wildlife_plan_tracker/core/reading/word_fields_reader.dart';

import '../../support/word_file_builder.dart';

/// What the invented form in `test/support/word/` says.
const _answers = [
  'Zoë Peña-Núñez',
  '“Doc” O’Example',
  'X',
  '',
  'Burn the north unit.\nSeed native grass & forbs.\nThird line: 5 < 6\tacres.',
  '',
  '212.5',
  'Test - ok',
  '✓',
];
const _outside = [
  'Our Test Form\nName:',
  'Nickname:',
  '',
  'Yes',
  'No\nNotes:',
  'Acres:',
  'of',
  'See the guide. Signed:',
  'Checked:',
  'End',
];

Uint8List _sample(String name) =>
    File('test/support/word/$name').readAsBytesSync();

WordFieldsRead _read(Uint8List bytes) {
  final reading = readWordBytes(bytes);
  expect(reading, isA<WordFieldsRead>());
  return reading as WordFieldsRead;
}

List<String> _texts(WordFieldsRead read) => [
  for (final field in read.fields) field.text,
];

Matcher _notRead(WordNotReadReason reason) => equals(WordNotRead(reason));

/// Every outcome a damaged copy of the sample may have: a reason, or, where
/// the damage is in a part that isn't read, the right answers.
void _expectReasonOrExact(WordReading reading, String what) {
  if (reading is! WordFieldsRead) return;
  expect(_texts(reading), _answers, reason: what);
  expect(reading.outside, _outside, reason: what);
}

void main() {
  group('S14-2: a form is read exactly', () {
    for (final name in ['form.doc', 'form.docx']) {
      test('S14-2: $name gives each field its number, its text as typed and '
          'the wording around it', () {
        final read = _read(_sample(name));
        expect(_texts(read), _answers);
        expect(
          [for (final field in read.fields) field.number],
          [for (var i = 1; i <= _answers.length; i++) i],
        );
        expect(read.outside, _outside);
        for (final (i, field) in read.fields.indexed) {
          expect(field.before, _outside[i]);
          expect(field.after, _outside[i + 1]);
        }
        expect(
          [
            for (final field in read.fields)
              if (field.isEmpty) field.number,
          ],
          [4, 6],
        );
      });
    }

    test('S14-2: a long answer over several lines is whole in both', () {
      final lines = [
        for (var i = 1; i <= 200; i++) 'Line $i of an invented answer.',
      ];
      expect(
        _texts(
          _read(buildDoc([DocPiece('A:${docField(lines.join('\r'))}\r')])),
        ),
        [lines.join('\n')],
      );
      final runs = lines.map(docxRun).join('<w:r><w:br/></w:r>');
      expect(_texts(_read(buildDocx('<w:p>${docxField(runs)}</w:p>'))), [
        lines.join('\n'),
      ]);
    });

    test('S14-2: a .doc in Windows 1252 and UTF-16 pieces reads across '
        'them', () {
      final doc = buildDoc([
        DocPiece('Name: \x13 FORM'),
        DocPiece.windows1252([
          ...'TEXT \x01\x14'.codeUnits,
          ...[0x93, 0x5A, 0x6F, 0xEB, 0x94, 0x20, 0x4F, 0x92], // “Zoë” O’
        ]),
        DocPiece('Exámple 🦌\x15 end\r'),
      ]);
      final read = _read(doc);
      expect(_texts(read), ['“Zoë” O’Exámple 🦌']);
      expect(read.outside, ['Name:', 'end']);
    });

    test('S14-2: a .doc with 4096-byte sectors reads', () {
      final doc = buildDoc([
        DocPiece('A ${docField('40')}\r'),
      ], sectorShift: 12);
      expect(_texts(_read(doc)), ['40']);
    });

    test('S14-2: a Word document embedded in a .doc is not read for it', () {
      final other = buildDocStreams([DocPiece('B ${docField('wrong')}\r')]);
      final doc = buildDoc([
        DocPiece('A ${docField('right')}\r'),
      ], embedded: other);
      expect(_texts(_read(doc)), ['right']);
    });

    test('S14-2: a .doc leaves out text deleted while changes were tracked, '
        'and shows a symbol as its character', () {
      const text =
          'A \x13 FORMTEXT \x01\x142192.5\x15 \x13 FORMTEXT \x01\x14(\x15';
      final doc = buildDoc(
        [DocPiece(text)],
        fonts: ['Arial', 'Wingdings'],
        runs: [
          (from: text.indexOf('92.5'), count: 1, properties: deletedProperties),
          (
            from: text.indexOf('('),
            count: 1,
            properties: symbolProperties(1, 0xF0FC),
          ),
        ],
      );
      expect(_texts(_read(doc)), ['212.5', '✓']);
    });

    test('S14-2: other fields are printed text, a field in an answer is part '
        'of it, and one in a code is neither', () {
      final link = docField('our guide', code: ' HYPERLINK "x" ');
      final hidden = docField('hidden');
      final read = _read(
        buildDoc([
          DocPiece(
            'See $link: ${docField('from $link too')} '
            '\x13 IF $hidden \x14page 2\x15\r',
          ),
        ]),
      );
      expect(_texts(read), ['from our guide too']);
      expect(read.outside, ['See our guide:', 'page 2']);
    });

    test('S14-2: a Word file with no fields gives its text and no fields', () {
      for (final bytes in [
        buildDoc([DocPiece('My own plan.\rPage 1\r')]),
        buildDocx(
          '<w:p>${docxRun('My own plan.')}</w:p><w:p>${docxRun('Page 1')}</w:p>',
        ),
      ]) {
        final read = _read(bytes);
        expect(read.fields, isEmpty);
        expect(read.outside, ['My own plan.\nPage 1']);
      }
    });

    test('S14-2: a .docx is read however its XML is written', () {
      final read = _read(
        buildDocx(
          '<!-- <w:t>not this</w:t> --><w:p w:x="a > b">'
          '<w:pPr><w:tabs><w:tab w:val="left"/></w:tabs></w:pPr>'
          '<w:r><w:t> trimmed </w:t></w:r>'
          '<w:r><w:fldChar w:fldCharType=\'begin\'><w:ffData/></w:fldChar></w:r>'
          '<w:r><w:instrText> FORM</w:instrText></w:r>'
          '<w:r><w:instrText>TEXT </w:instrText></w:r>'
          '<w:r><w:fldChar w:fldCharType="separate"/></w:r>'
          '${docxRun('caf&#xE9; &#8220;a&#x201D; ')}'
          '<w:r><w:t><![CDATA[<b>&amp;]]></w:t></w:r>'
          '<w:del><w:r><w:t>gone</w:t></w:r></w:del>'
          '<mc:AlternateContent><mc:Choice><w:r><w:t>!</w:t></w:r></mc:Choice>'
          '<mc:Fallback><w:r><w:t>twice</w:t></w:r></mc:Fallback>'
          '</mc:AlternateContent>'
          '<w:r><w:fldChar w:fldCharType="end"/></w:r>'
          '<w:r><w:pict><w:txbxContent><w:p><w:r><w:t>box</w:t></w:r></w:p>'
          '</w:txbxContent></w:pict></w:r>'
          '</w:p>',
        ),
      );
      expect(_texts(read), ['café “a” <b>&amp;!']);
      expect(read.outside, ['trimmed', '']);
    });

    test('S14-2: half a surrogate pair and an impossible character become '
        'U+FFFD, which a screen can show', () {
      expect(_texts(_read(buildDoc([DocPiece(docField('a\uD83Eb'))]))), [
        'a\uFFFDb',
      ]);
      expect(
        _texts(
          _read(
            buildDocx(
              '<w:p>${docxField(docxRun('a&#xD83E;b&#x13;&#0;&#x110000;'))}</w:p>',
            ),
          ),
        ),
        ['a\uFFFDb \uFFFD\uFFFD'],
      );
    });
  });

  group('S14-2: a file is told by its content', () {
    late Directory folder;
    setUp(() => folder = Directory.systemTemp.createTempSync('s14_2_'));
    tearDown(() => folder.deleteSync(recursive: true));

    Future<WordReading> readAs(String name, List<int> bytes) {
      final file = File('${folder.path}/$name')..writeAsBytesSync(bytes);
      return readWordFile(file.path);
    }

    test(
      'S14-2: a .docx named .doc, and a .doc named .docx, are read',
      () async {
        for (final (name, sample) in [
          ('plan.doc', 'form.docx'),
          ('plan.docx', 'form.doc'),
        ]) {
          final reading = await readAs(name, _sample(sample));
          expect(_texts(reading as WordFieldsRead), _answers, reason: name);
        }
      },
    );

    test('S14-2: an RTF and a web page named .doc each say so', () async {
      expect(
        await readAs('plan.doc', ascii.encode(r'{\rtf1\ansi Plan}')),
        _notRead(WordNotReadReason.richText),
      );
      for (final page in [
        '<html xmlns:w="urn:x"><body>Plan</body></html>',
        '\uFEFF\r\n<!DOCTYPE html>\n<p>Plan',
        '<?xml version="1.0"?>\n<!-- made by hand -->\n<HTML><p>Plan',
        'MIME-Version: 1.0\nContent-Type: multipart/related',
      ]) {
        expect(
          await readAs('plan.doc', utf8.encode(page)),
          _notRead(WordNotReadReason.webPage),
          reason: page,
        );
      }
      final utf16 = [
        0xFF,
        0xFE,
        for (final unit in '<html><body>'.codeUnits) ...[unit, 0],
      ];
      expect(
        readWordBytes(Uint8List.fromList(utf16)),
        _notRead(WordNotReadReason.webPage),
      );
    });

    test('S14-2: other files are not Word files', () {
      for (final bytes in [
        ascii.encode('%PDF-1.7\n'),
        ascii.encode('Just a note.'),
        utf8.encode('<?xml version="1.0"?><w:wordDocument/>'),
        buildZip({'xl/workbook.xml': utf8.encode('<workbook/>')}),
        buildZip({'word/document.xml': utf8.encode('<other/>')}),
        buildCompoundFile({'Workbook': Uint8List(10)}),
        Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]),
      ]) {
        expect(readWordBytes(bytes), _notRead(WordNotReadReason.notWord));
      }
    });

    test('S14-2: a file from Word 95 or earlier says so', () {
      final text = [DocPiece('Plan')];
      expect(
        readWordBytes(buildDoc(text, ident: 0xA5DC)),
        _notRead(WordNotReadReason.oldWord),
      );
      expect(
        readWordBytes(Uint8List.fromList([0xDB, 0xA5, 0x2D, 0])),
        _notRead(WordNotReadReason.oldWord),
      );
    });

    test('S14-2: a file with a password says so', () {
      for (final bytes in [
        _sample('form_password.doc'),
        _sample('form_password.docx'),
        buildDoc([DocPiece('Plan')], flags: 0x0300),
      ]) {
        expect(readWordBytes(bytes), _notRead(WordNotReadReason.password));
      }
    });

    test('S14-2: a missing file, a folder and an empty file give a '
        'reason', () async {
      expect(
        await readWordFile('${folder.path}/none.doc'),
        _notRead(WordNotReadReason.unreadable),
      );
      expect(
        await readWordFile(folder.path),
        _notRead(WordNotReadReason.unreadable),
      );
      expect(
        await readAs('empty.doc', const []),
        _notRead(WordNotReadReason.damaged),
      );
    });

    test('S14-2: a file over 50 MB is not opened', () async {
      final file = File('${folder.path}/big.doc');
      final out = file.openSync(mode: FileMode.write)
        ..truncateSync(maxPlanFileBytes + 1);
      out.closeSync();
      expect(
        await readWordFile(file.path),
        _notRead(WordNotReadReason.tooLarge),
      );
    });
  });

  group('S14-2: damaged and crafted files give a reason', () {
    test('S14-2: cut at any length, a .docx is refused', () {
      final whole = _sample('form.docx');
      for (var length = 4; length < whole.length; length++) {
        expect(
          readWordBytes(Uint8List.sublistView(whole, 0, length)),
          _notRead(WordNotReadReason.damaged),
          reason: '$length bytes',
        );
      }
    });

    test('S14-2: cut at any length, a .doc gives a reason or every answer, '
        'never some', () {
      final whole = _sample('form.doc');
      var refused = 0;
      for (var length = 0; length < whole.length; length++) {
        final reading = readWordBytes(Uint8List.sublistView(whole, 0, length));
        _expectReasonOrExact(reading, '$length bytes');
        if (reading is WordNotRead) refused++;
      }
      expect(refused, greaterThan(whole.length ~/ 2));
    });

    test('S14-2: with bytes changed anywhere, reading ends and never '
        'throws', () {
      final random = Random(142);
      for (final name in ['form.doc', 'form.docx']) {
        final whole = _sample(name);
        for (var round = 0; round < 3000; round++) {
          final bytes = Uint8List.fromList(whole);
          for (var i = 0; i <= random.nextInt(8); i++) {
            // Half of them in the header, where the offsets are.
            final within = random.nextBool() ? 1024 : bytes.length;
            bytes[random.nextInt(within)] = random.nextBool()
                ? 0xFF
                : random.nextInt(256);
          }
          expect(readWordBytes(bytes), isA<WordReading>());
        }
      }
    });

    test('S14-2: sectors that loop are refused', () {
      final good = buildDoc([DocPiece('A ${docField('40')}\r')]);
      expect(_texts(_read(good)), ['40']);
      // The table of sectors is at byte 512: sector 1 is the directory's
      // only one, and the text's stream starts at sector 2.
      for (final (sector, next) in [(1, 1), (2, 2), (3, 2)]) {
        final bytes = Uint8List.fromList(good);
        ByteData.sublistView(bytes)
            .setUint32(512 + sector * 4, next, Endian.little);
        expect(
          readWordBytes(bytes),
          _notRead(WordNotReadReason.damaged),
          reason: 'sector $sector to $next',
        );
      }
      // Two directory entries that name each other: read once each.
      final bytes = Uint8List.fromList(good);
      ByteData.sublistView(bytes)
          .setUint32(1024 + 128 * 2 + 72, 1, Endian.little);
      expect(_texts(_read(bytes)), ['40']);
    });

    test('S14-2: text said to be longer than it is is refused', () {
      expect(
        readWordBytes(buildDoc([DocPiece('Plan')], characters: 0xFFFFFFF0)),
        _notRead(WordNotReadReason.damaged),
      );
    });

    test('S14-2: pieces that repeat the same text past the limit are '
        'refused', () {
      // Each piece is the same 40,000 characters.
      final streams = buildDocStreams([DocPiece('a' * 40000)]);
      const pieces = 200;
      final table = [for (var i = 0; i <= pieces; i++) i * 40000];
      final clx = BytesBuilder()
        ..addByte(2)
        ..add(_u32(4 * (pieces + 1) + 8 * pieces));
      for (final start in table) {
        clx.add(_u32(start));
      }
      for (var i = 0; i < pieces; i++) {
        clx
          ..add([0, 0])
          ..add(_u32(docTextStart))
          ..add([0, 0]);
      }
      final main = Uint8List.fromList(streams['WordDocument']!);
      ByteData.sublistView(main)
        ..setUint32(76, pieces * 40000, Endian.little)
        ..setUint32(154 + 8 * 33, 0, Endian.little)
        ..setUint32(158 + 8 * 33, clx.length, Endian.little)
        ..setUint32(158 + 8 * 15, 0, Endian.little);
      expect(
        readWordBytes(
          buildCompoundFile({
            'WordDocument': main,
            '1Table': clx.toBytes(),
          }, sectorShift: 12),
        ),
        _notRead(WordNotReadReason.tooLarge),
      );
    });

    test('S14-2: more marked runs than a plan could have are refused', () {
      // 4,000 pages of properties, all of them the one page of 30 runs.
      final streams = buildDocStreams(
        [DocPiece('a' * 1100000)],
        runs: [
          for (var i = 0; i < 30; i++)
            (from: i * 2, count: 1, properties: deletedProperties),
        ],
      );
      const pages = 4000;
      final list = [
        ...Uint8List(4 * (pages + 1)),
        for (var i = 0; i < pages; i++) ..._u32(1),
      ];
      final main = Uint8List.fromList(streams['WordDocument']!);
      final table = streams['1Table']!;
      ByteData.sublistView(main)
        ..setUint32(154 + 8 * 12, table.length, Endian.little)
        ..setUint32(158 + 8 * 12, list.length, Endian.little);
      expect(
        readWordBytes(
          buildCompoundFile({
            'WordDocument': main,
            '1Table': [...table, ...list],
          }, sectorShift: 12),
        ),
        _notRead(WordNotReadReason.tooLarge),
      );
    });

    test('S14-2: a .docx that unpacks past the limit is refused, whatever '
        'size it claims', () {
      final xml = documentXml(
        '<w:p>${docxRun(' ' * maxDocumentXmlBytes)}</w:p>',
      );
      final zip = buildZip({'word/document.xml': xml});
      expect(zip.length, lessThan(100000));
      expect(readWordBytes(zip), _notRead(WordNotReadReason.tooLarge));
      // The same, with its true size replaced by a small one or none.
      for (final claim in [1000, 0]) {
        final lying = Uint8List.fromList(zip);
        final data = ByteData.sublistView(lying);
        for (var i = 0; i + 4 <= lying.length; i++) {
          if (data.getUint32(i, Endian.little) == xml.length) {
            data.setUint32(i, claim, Endian.little);
          }
        }
        expect(
          readWordBytes(lying),
          _notRead(WordNotReadReason.damaged),
          reason: 'claims $claim',
        );
      }
    });

    test('S14-2: more fields than a form has are refused', () {
      final fields = docxField('') * (maxWordFields + 1);
      expect(
        readWordBytes(buildDocx('<w:p>$fields</w:p>')),
        _notRead(WordNotReadReason.tooLarge),
      );
    });

    test('S14-2: a field that never ends, a document cut inside, a document '
        'type and text that is not UTF-8 are damaged', () {
      final open = docxField(docxRun('40')).split('<w:r>')..removeLast();
      Uint8List docx(List<int> xml) => buildZip({'word/document.xml': xml});
      final xml = utf8.decode(documentXml('<w:p>${docxRun('Plan')}</w:p>'));
      for (final (what, bytes) in [
        ('open field, .docx', buildDocx('<w:p>${open.join('<w:r>')}</w:p>')),
        (
          'open field, .doc',
          buildDoc([DocPiece('\x13 FORMTEXT \x1440 acres')]),
        ),
        ('cut', docx(utf8.encode(xml.substring(0, xml.length - 20)))),
        ('open tag', docx(utf8.encode('<w:document><w:p w:x="'))),
        (
          'document type',
          docx(utf8.encode('<!DOCTYPE a [<!ENTITY b "c">]>$xml')),
        ),
        ('Latin-1', docx(latin1.encode(xml.replaceFirst('Plan', 'Plán')))),
        (
          'two documents',
          buildZip({
            'word/document.xml': utf8.encode(xml),
            'word/document2.xml': utf8.encode(xml),
          }),
        ),
      ]) {
        expect(
          readWordBytes(bytes),
          _notRead(WordNotReadReason.damaged),
          reason: what,
        );
      }
    });

    test('S14-2: a very long run of spaces, or a very long tag, takes no '
        'longer than its length', () {
      const count = 2000000;
      final spaces = ' ' * count;
      final watch = Stopwatch()..start();
      expect(
        _texts(
          _read(
            buildDocx(
              '<w:p>${docxField(docxRun('a${'&#x2002;' * 1000000}b'))}</w:p>',
            ),
          ),
        ).single,
        hasLength(1000002),
      );
      for (final body in [
        '<w:p><w:r><w:t>a${spaces}b</w:t></w:r></w:p>',
        '<w:p><w:r><w:t ${'x' * count}>a b</w:t></w:r></w:p>',
      ]) {
        expect(_read(buildDocx(body)).outside, ['a b']);
      }
      expect(watch.elapsed, lessThan(const Duration(seconds: 20)));
    });

    test('S14-2: fields nested very deep are read without trouble', () {
      const depth = 100000;
      final doc = buildDoc([
        DocPiece('${'\x13 X \x14' * depth}deep${'\x15' * depth}\r'),
      ], sectorShift: 12);
      expect(_read(doc).outside, ['deep']);
    });
  });
}

List<int> _u32(int value) =>
    (ByteData(4)..setUint32(0, value, Endian.little)).buffer.asUint8List();
