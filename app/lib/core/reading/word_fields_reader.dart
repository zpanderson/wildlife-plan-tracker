/// Reads the form fields of a Word file, `.doc` or `.docx`, offline
/// (S14-2; plan-reading.md 6.4).
///
/// The files come from strangers. Neither function throws: a file that
/// can't be read gives a [WordNotRead] with its reason.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import '../domain/plan_document.dart';
import '../domain/plan_reading/word_fields.dart';
import 'word/compound_file.dart';
import 'word/doc_text.dart';
import 'word/docx_text.dart';
import 'word/field_scan.dart';

/// Reads the file at [path] in an isolate of its own, so a long one doesn't
/// hold up the screen. A file over [maxPlanFileBytes] isn't opened.
Future<WordReading> readWordFile(String path) async {
  try {
    return await Isolate.run(() {
      final Uint8List bytes;
      try {
        final file = File(path);
        if (file.lengthSync() > maxPlanFileBytes) {
          return const WordNotRead(WordNotReadReason.tooLarge);
        }
        bytes = file.readAsBytesSync();
      } on FileSystemException {
        return const WordNotRead(WordNotReadReason.unreadable);
      }
      return readWordBytes(bytes);
    });
  } on Object {
    return const WordNotRead(WordNotReadReason.damaged);
  }
}

/// Reads a file's [bytes]. What they are is told from the bytes alone,
/// never from a name.
WordReading readWordBytes(Uint8List bytes) {
  try {
    if (bytes.length > maxPlanFileBytes) {
      return const WordNotRead(WordNotReadReason.tooLarge);
    }
    final scan = FieldScan();
    if (CompoundFile.matches(bytes)) {
      final file = CompoundFile(bytes);
      if (!file.has('WordDocument')) {
        // A .docx with a password is kept whole, encrypted, in one of these.
        return WordNotRead(
          file.has('EncryptedPackage')
              ? WordNotReadReason.password
              : WordNotReadReason.notWord,
        );
      }
      scanDoc(file, scan);
    } else if (_startsWith(bytes, const [0x50, 0x4B, 0x03, 0x04])) {
      scanDocx(bytes, scan);
    } else {
      return WordNotRead(_otherKind(bytes));
    }
    return scan.finish();
  } on WordReadStopped catch (stopped) {
    return WordNotRead(stopped.reason);
  } on Object {
    // An offset outside its part, text that isn't text, or a zip
    // package:archive refuses.
    return const WordNotRead(WordNotReadReason.damaged);
  }
}

bool _startsWith(Uint8List bytes, List<int> start) {
  if (bytes.length < start.length) return false;
  for (final (i, byte) in start.indexed) {
    if (bytes[i] != byte) return false;
  }
  return true;
}

/// How much of a file is looked at to tell its kind.
const _headBytes = 4096;

final _webPage = RegExp(
  r'^mime-version:|^<(?:[^]*<)?(?:!doctype\s+html|html|head|body|meta|table)'
  r'[\s>]',
);

WordNotReadReason _otherKind(Uint8List bytes) {
  if (bytes.isEmpty) return WordNotReadReason.damaged;
  // Word 6 and Word for DOS files have no container.
  if (_startsWith(bytes, const [0xDB, 0xA5]) ||
      _startsWith(bytes, const [0xDC, 0xA5]) ||
      _startsWith(bytes, const [0x31, 0xBE])) {
    return WordNotReadReason.oldWord;
  }
  // Without zeros and byte order marks, UTF-16 reads as ASCII does here.
  final head = latin1
      .decode([
        for (final byte in bytes.take(min(_headBytes, bytes.length)))
          if (byte != 0 && byte < 0x80) byte,
      ])
      .trimLeft()
      .toLowerCase();
  if (head.startsWith(r'{\rtf')) return WordNotReadReason.richText;
  if (_webPage.hasMatch(head)) return WordNotReadReason.webPage;
  return WordNotReadReason.notWord;
}
