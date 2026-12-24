import 'dart:math';
import 'dart:typed_data';

import 'field_scan.dart';

/// A compound file ([MS-CFB]), the container of a `.doc` and of a password
/// protected `.docx`: its top-level streams by name.
///
/// The bytes are untrusted: every sector is checked against the file, and
/// a chain of sectors can't be longer than the file has sectors, so one
/// that loops is refused. Throws `WordReadStopped`.
final class CompoundFile {
  CompoundFile(this._bytes) : _data = ByteData.sublistView(_bytes) {
    checkWord(_bytes.length >= 512);
    final shift = _data.getUint16(30, Endian.little);
    checkWord(shift == 9 || shift == 12);
    checkWord(_data.getUint16(32, Endian.little) == _miniShift);
    _sectorSize = 1 << shift;
    // Rounded up: a last sector may be cut short, which matters only to
    // what is read from it.
    _sectors = max(0, (_bytes.length - 1) ~/ _sectorSize);
    _miniCutoff = _u32(56);
    _readFat(count: _u32(44));
    _readDirectory(_u32(48));
    _miniFat = _words(_chain(_u32(60), _fat));
  }

  static const _signature = [0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1];

  /// Whether [bytes] begin as a compound file does.
  static bool matches(Uint8List bytes) {
    if (bytes.length < _signature.length) return false;
    for (final (i, byte) in _signature.indexed) {
      if (bytes[i] != byte) return false;
    }
    return true;
  }

  /// This and above: the end of a chain, a free sector or a table's own.
  static const _endOfChain = 0xFFFFFFFC;
  static const _miniShift = 6;
  static const _entrySize = 128;

  final Uint8List _bytes;
  final ByteData _data;
  late final int _sectorSize;
  late final int _sectors;
  late final int _miniCutoff;
  late final Uint32List _fat;
  late final Uint32List _miniFat;
  late final Uint8List _mini;
  final _streams = <String, ({int start, int size})>{};

  int _u32(int at) => _data.getUint32(at, Endian.little);

  /// Whether there is a top-level stream called [name].
  bool has(String name) => _streams.containsKey(name);

  /// The top-level stream called [name].
  Uint8List stream(String name) {
    final entry = _streams[name];
    checkWord(entry != null);
    final (:start, :size) = entry!;
    if (size >= _miniCutoff) return _read(_chain(start, _fat), size);
    const miniSize = 1 << _miniShift;
    checkWord(size <= _mini.length);
    final sectors = _chain(start, _miniFat);
    checkWord(sectors.length * miniSize >= size);
    final out = Uint8List(size);
    for (var done = 0; done < size; done += miniSize) {
      final from = sectors[done ~/ miniSize] * miniSize;
      final length = min(miniSize, size - done);
      checkWord(from + length <= _mini.length);
      out.setRange(done, done + length, _mini, from);
    }
    return out;
  }

  int _offset(int sector) {
    checkWord(sector < _sectors);
    return (sector + 1) * _sectorSize;
  }

  /// The sectors from [start], following [table].
  List<int> _chain(int start, Uint32List table) {
    final out = <int>[];
    for (var at = start; at < _endOfChain; at = table[at]) {
      checkWord(at < table.length && out.length < table.length);
      out.add(at);
    }
    return out;
  }

  /// The first [size] bytes of [sectors], all of them unless given.
  Uint8List _read(List<int> sectors, [int? size]) {
    final length = size ?? sectors.length * _sectorSize;
    checkWord(
      length <= _bytes.length && length <= sectors.length * _sectorSize,
    );
    final out = Uint8List(length);
    for (var done = 0; done < length; done += _sectorSize) {
      final from = _offset(sectors[done ~/ _sectorSize]);
      final count = min(_sectorSize, length - done);
      checkWord(from + count <= _bytes.length);
      out.setRange(done, done + count, _bytes, from);
    }
    return out;
  }

  /// [sectors]' bytes as 32-bit numbers.
  Uint32List _words(List<int> sectors) {
    final data = ByteData.sublistView(_read(sectors));
    final out = Uint32List(data.lengthInBytes ~/ 4);
    for (var i = 0; i < out.length; i++) {
      out[i] = data.getUint32(i * 4, Endian.little);
    }
    return out;
  }

  /// The table of which sector follows which: [count] sectors, listed in
  /// the header (109) and then in sectors that each name the next.
  void _readFat({required int count}) {
    checkWord(count <= _sectors);
    final listed = <int>[];
    for (var i = 0; i < 109 && listed.length < count; i++) {
      listed.add(_u32(76 + i * 4));
    }
    var next = _u32(68);
    while (listed.length < count) {
      final at = _offset(next);
      checkWord(at + _sectorSize <= _bytes.length);
      final names = _sectorSize ~/ 4 - 1;
      for (var i = 0; i < names && listed.length < count; i++) {
        listed.add(_u32(at + i * 4));
      }
      next = _u32(at + names * 4);
    }
    _fat = _words(listed);
  }

  /// The streams directly under the root. A document embedded in this one
  /// has streams of the same names in a folder of its own, so the tree is
  /// walked rather than every entry taken.
  void _readDirectory(int start) {
    final entries = _read(_chain(start, _fat));
    final data = ByteData.sublistView(entries);
    final count = entries.length ~/ _entrySize;
    int number(int entry, int at) =>
        data.getUint32(entry * _entrySize + at, Endian.little);

    checkWord(count > 0);
    _mini = _read(_chain(number(0, 116), _fat), number(0, 120));
    final seen = <int>{};
    final toVisit = [number(0, 76)];
    while (toVisit.isNotEmpty) {
      final entry = toVisit.removeLast();
      if (entry >= count || !seen.add(entry)) continue;
      toVisit
        ..add(number(entry, 68))
        ..add(number(entry, 72));
      final base = entry * _entrySize;
      final nameBytes = data.getUint16(base + 64, Endian.little);
      if (entries[base + 66] != 2 || nameBytes < 2 || nameBytes > 64) continue;
      final name = String.fromCharCodes([
        for (var i = 0; i < nameBytes - 2; i += 2)
          data.getUint16(base + i, Endian.little),
      ]);
      _streams[name] = (start: number(entry, 116), size: number(entry, 120));
    }
  }
}
