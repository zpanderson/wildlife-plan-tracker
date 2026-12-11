// A one-page PDF that needs a password to open, for S06-15 AC2: `pdf`
// writes no encryption, so this file is written here, by hand, with the
// PDF standard security handler's revision 2 (40-bit RC4; ISO 32000-1,
// 7.6.3, algorithms 2, 3, 4 and 1). Its page says [passwordPdfText].
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// What the page of [passwordPdf] says, once opened with its password.
const passwordPdfText = 'Locked receipt';

/// The bytes of a one-page Letter PDF whose user password is
/// [userPassword] and owner password [ownerPassword]. Its content stream is
/// encrypted, so a reader can show the page only with a password.
Uint8List passwordPdf({
  String userPassword = 'secret',
  String ownerPassword = 'owner',
}) {
  final id = Uint8List.fromList(List.generate(16, (i) => 0x30 + i));
  const permissions = -44; // print and copy on; change and notes off
  final owner = _rc4(
    md5.convert(_padded(ownerPassword)).bytes.sublist(0, 5),
    _padded(userPassword),
  );
  final fileKey = md5
      .convert([
        ..._padded(userPassword),
        ...owner,
        ...[for (var i = 0; i < 4; i++) (permissions >> (8 * i)) & 0xff],
        ...id,
      ])
      .bytes
      .sublist(0, 5);
  final user = _rc4(fileKey, _padding);

  const contentObject = 4;
  final objectKey = md5
      .convert([...fileKey, contentObject & 0xff, 0, 0, 0, 0])
      .bytes
      .sublist(0, 10);
  final content = _rc4(
    objectKey,
    latin1.encode('BT /F1 24 Tf 72 700 Td ($passwordPdfText) Tj ET'),
  );

  final out = BytesBuilder();
  final offsets = <int>[];
  void write(String text) => out.add(latin1.encode(text));
  void object(int number, String body, [List<int>? stream]) {
    offsets.add(out.length);
    write('$number 0 obj\n$body\n');
    if (stream != null) {
      write('stream\n');
      out.add(stream);
      write('\nendstream\n');
    }
    write('endobj\n');
  }

  write('%PDF-1.4\n');
  object(1, '<< /Type /Catalog /Pages 2 0 R >>');
  object(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 >>');
  object(
    3,
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] '
    '/Resources << /Font << /F1 5 0 R >> >> /Contents 4 0 R >>',
  );
  object(contentObject, '<< /Length ${content.length} >>', content);
  object(5, '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>');
  object(
    6,
    '<< /Filter /Standard /V 1 /R 2 /O <${_hex(owner)}> '
    '/U <${_hex(user)}> /P $permissions >>',
  );
  final xref = out.length;
  write('xref\n0 ${offsets.length + 1}\n0000000000 65535 f \n');
  for (final offset in offsets) {
    write('${offset.toString().padLeft(10, '0')} 00000 n \n');
  }
  write(
    'trailer\n<< /Size ${offsets.length + 1} /Root 1 0 R /Encrypt 6 0 R '
    '/ID [<${_hex(id)}> <${_hex(id)}>] >>\nstartxref\n$xref\n%%EOF\n',
  );
  return out.takeBytes();
}

/// The standard handler's 32 bytes of padding (algorithm 2, step a).
const _padding = [
  0x28, 0xBF, 0x4E, 0x5E, 0x4E, 0x75, 0x8A, 0x41, //
  0x64, 0x00, 0x4E, 0x56, 0xFF, 0xFA, 0x01, 0x08,
  0x2E, 0x2E, 0x00, 0xB6, 0xD0, 0x68, 0x3E, 0x80,
  0x2F, 0x0C, 0xA9, 0xFE, 0x64, 0x53, 0x69, 0x7A,
];

/// [password]'s first 32 bytes, padded to 32 with [_padding].
List<int> _padded(String password) {
  final bytes = latin1.encode(password);
  return [...bytes.take(32), ..._padding.take(32 - bytes.length.clamp(0, 32))];
}

/// RC4 of [data] with [key].
List<int> _rc4(List<int> key, List<int> data) {
  final s = List<int>.generate(256, (i) => i);
  for (var i = 0, j = 0; i < 256; i++) {
    j = (j + s[i] + key[i % key.length]) & 0xff;
    final t = s[i];
    s[i] = s[j];
    s[j] = t;
  }
  final out = <int>[];
  for (var n = 0, i = 0, j = 0; n < data.length; n++) {
    i = (i + 1) & 0xff;
    j = (j + s[i]) & 0xff;
    final t = s[i];
    s[i] = s[j];
    s[j] = t;
    out.add(data[n] ^ s[(s[i] + s[j]) & 0xff]);
  }
  return out;
}

String _hex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
