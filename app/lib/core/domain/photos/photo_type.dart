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
/// its major brand (bytes 8 to 11) and the compatible brands from byte 16
/// up to the box's end, as far as [head] goes.
PhotoType? _isoBrandType(List<int> head) {
  final boxSize = (head[0] << 24) | (head[1] << 16) | (head[2] << 8) | head[3];
  final brands = <String>{_ascii(head, 8, 12)};
  final end = boxSize < head.length ? boxSize : head.length;
  for (var offset = 16; offset + 4 <= end; offset += 4) {
    brands.add(_ascii(head, offset, offset + 4));
  }
  if (brands.any(_heicBrands.contains)) return PhotoType.heic;
  if (brands.any(_avifBrands.contains)) return null;
  if (brands.any(_heifBrands.contains)) return PhotoType.heif;
  return null;
}

bool _startsWith(List<int> bytes, List<int> prefix) {
  if (bytes.length < prefix.length) return false;
  for (var i = 0; i < prefix.length; i++) {
    if (bytes[i] != prefix[i]) return false;
  }
  return true;
}

String _ascii(List<int> bytes, int start, int end) =>
    String.fromCharCodes(bytes.sublist(start, end).map((b) => b & 0x7F));
