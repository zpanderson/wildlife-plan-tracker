/// Which files are photos, from their content (S03-14 AC1, PHO-1, Q62).
library;

/// A photo type the app accepts. The type comes from the file's first bytes,
/// never its name, so `IMG_0001.jpg` holding a PNG is a PNG.
enum PhotoType {
  jpeg('image/jpeg', 'jpg'),
  png('image/png', 'png'),
  heic('image/heic', 'heic'),
  heif('image/heif', 'heif');

  const PhotoType(this.mimeType, this.extension);

  /// The MIME type stored in `photos.mime_type`.
  final String mimeType;

  /// The extension the stored original gets (S03-23's photo extensions).
  final String extension;

  /// The type stored as [mimeType], or null for one this version doesn't
  /// know.
  static PhotoType? fromMimeType(String mimeType) {
    for (final type in values) {
      if (type.mimeType == mimeType) return type;
    }
    return null;
  }
}

/// How many leading bytes [sniffPhotoType] looks at.
const photoSniffLength = 32;

/// The fewest bytes [sniffPhotoType] reads a type from: a `ftyp` box needs
/// its size, its name and its major brand.
const _minimumSniffBytes = 12;

const _pngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

/// The brands of a HEVC-coded HEIF file: HEIC.
const _heicBrands = {'heic', 'heix', 'heim', 'heis', 'hevc', 'hevx'};

/// The brands of a HEIF file with no HEIC brand: HEIF.
const _heifBrands = {'mif1', 'msf1'};

/// The brands of AVIF, which is a HEIF container too but isn't one of the
/// app's photo types (see the S03-14 handoff).
const _avifBrands = {'avif', 'avis'};

/// The photo type of a file starting with [bytes], or null when it isn't a
/// JPEG, PNG, HEIC or HEIF photo. Only the first [photoSniffLength] bytes
/// are read; fewer than 12 give null.
PhotoType? sniffPhotoType(List<int> bytes) {
  final head = bytes.length > photoSniffLength
      ? bytes.sublist(0, photoSniffLength)
      : bytes;
  if (head.length < _minimumSniffBytes) return null;
  if (head[0] == 0xFF && head[1] == 0xD8 && head[2] == 0xFF) {
    return PhotoType.jpeg;
  }
  if (_startsWith(head, _pngSignature)) return PhotoType.png;
  if (_ascii(head, 4, 8) == 'ftyp') return _isoBrandType(head);
  return null;
}

/// HEIC or HEIF from an ISO base media `ftyp` box at the start of [head]:
/// its major brand and the compatible brands after it, up to the box's end,
/// as far as [head] goes.
///
/// A box's size is its first 4 bytes. Size 1 means a 64-bit size follows the
/// box's name (bytes 8 to 15), so the major brand starts at byte 16; size 0
/// means the box runs to the end of the data (S04-26 AC2). A brand with a
/// byte over `0x7F` isn't a brand: it matches none, and with no other brand
/// the type isn't known.
PhotoType? _isoBrandType(List<int> head) {
  final size = _uint32(head, 0);
  final int brandsStart;
  final int end;
  if (size == 1) {
    // The 64-bit size; one of 4 GB or more is past any [head].
    brandsStart = 16;
    if (head.length < brandsStart + 4) return null;
    end = _uint32(head, 8) != 0 ? head.length : _uint32(head, 12);
  } else {
    brandsStart = 8;
    end = size == 0 ? head.length : size;
  }
  final last = end < head.length ? end : head.length;
  // The major brand, then the minor version (4 bytes), then the
  // compatible brands.
  final brands = <String?>{_ascii(head, brandsStart, brandsStart + 4)};
  for (var offset = brandsStart + 8; offset + 4 <= last; offset += 4) {
    brands.add(_ascii(head, offset, offset + 4));
  }
  if (brands.any(_heicBrands.contains)) return PhotoType.heic;
  if (brands.any(_avifBrands.contains)) return null;
  if (brands.any(_heifBrands.contains)) return PhotoType.heif;
  return null;
}

int _uint32(List<int> bytes, int start) =>
    (bytes[start] << 24) |
    (bytes[start + 1] << 16) |
    (bytes[start + 2] << 8) |
    bytes[start + 3];

bool _startsWith(List<int> bytes, List<int> prefix) {
  if (bytes.length < prefix.length) return false;
  for (var i = 0; i < prefix.length; i++) {
    if (bytes[i] != prefix[i]) return false;
  }
  return true;
}

/// The bytes from [start] to [end] as ASCII text, or null when one is over
/// `0x7F`: a box's name and its brands are ASCII, so such bytes are never
/// read through a mask as one (S04-26 AC2).
String? _ascii(List<int> bytes, int start, int end) {
  final part = bytes.sublist(start, end);
  if (part.any((b) => b < 0 || b > 0x7F)) return null;
  return String.fromCharCodes(part);
}
