/// The PDF written straight to its file (S06-11; design 6.8, step 3).
///
/// `pdf` 3.13.1's output-stream serialization (`PdfDocument.write`) writes
/// the document to a `PdfStream` without first making the whole file in
/// memory; this stream passes what it is given to the file in 64 KB pieces,
/// so the render holds the document's objects and one piece, not the file.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';

/// A [PdfStream] that writes to an open file.
final class FilePdfStream extends PdfStream {
  FilePdfStream(this._file);

  final RandomAccessFile _file;
  final _piece = Uint8List(1 << 16);
  var _used = 0;
  var _written = 0;

  @override
  int get offset => _written + _used;

  @override
  void putByte(int s) {
    if (_used == _piece.length) flush();
    _piece[_used++] = s;
  }

  @override
  void putBytes(List<int> s) {
    if (s.length > _piece.length - _used) {
      flush();
      if (s.length >= _piece.length) {
        _file.writeFromSync(s);
        _written += s.length;
        return;
      }
    }
    _piece.setRange(_used, _used + s.length, s);
    _used += s.length;
  }

  @override
  void putStream(PdfStream s) => putBytes(s.output());

  /// Writes what is held to the file.
  void flush() {
    if (_used == 0) return;
    _file.writeFromSync(_piece, 0, _used);
    _written += _used;
    _used = 0;
  }

  /// Only a verbose document's debug comments go back into what was
  /// written; the renderer never makes one.
  @override
  void setBytes(int offset, Iterable<int> iterable) =>
      throw UnsupportedError('A file stream is written once');

  /// The file is the output.
  @override
  Uint8List output() =>
      throw UnsupportedError('A file stream has no output in memory');
}
