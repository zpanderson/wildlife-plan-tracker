// The map's imagery layers, from `assets/map/base_layer.json` (S03-8 AC7;
// M8, D13, D20). Pure Dart with only `dart:` and `core/` imports, like the
// other bundled data parsers, so a refreshed file (CAD-4) passes the same
// parser.
import 'dart:convert';

import '../catalog/data_file_checks.dart';

/// How many zoom levels past [BaseLayer.maxNativeZoom] the map may go,
/// enlarging the deepest real tiles so small shapes can still be drawn
/// (S03-8 AC7).
const overZoomLevels = 3;

/// One imagery layer: where its tiles come from and how to credit them.
final class BaseLayer {
  const BaseLayer({
    required this.id,
    required this.name,
    required this.tileUrl,
    required this.minZoom,
    required this.maxNativeZoom,
    required this.tileSize,
    required this.attribution,
    required this.attributionUrl,
    required this.source,
    required this.retrieved,
  });

  /// Permanent id, also the tile store's folder name (`map_tiles/<id>/`).
  final String id;

  /// What the layer is, e.g. "USGS imagery".
  final String name;

  /// An `https` template with `{z}`, `{x}` and `{y}`.
  final String tileUrl;

  /// The least zoom with real tiles; the map's least zoom.
  final int minZoom;

  /// The deepest zoom with real tiles.
  final int maxNativeZoom;

  /// Tile width and height in pixels.
  final int tileSize;

  /// The credit, as the service gives it, shown on the map.
  final String attribution;

  /// Where the credit links to.
  final String attributionUrl;

  /// Where these values were read.
  final String source;

  /// When they were read (date-only UTC).
  final DateTime retrieved;

  /// The map's deepest zoom: [maxNativeZoom] plus [overZoomLevels].
  int get maxZoom => maxNativeZoom + overZoomLevels;

  /// The tile's address: [tileUrl] with `{z}`, `{x}` and `{y}` filled in.
  Uri tileUri(int z, int x, int y) => Uri.parse(
    tileUrl
        .replaceAll('{z}', '$z')
        .replaceAll('{x}', '$x')
        .replaceAll('{y}', '$y'),
  );

  /// The tile server's origin, e.g. `https://basemap.nationalmap.gov/`.
  Uri get origin {
    final uri = Uri.parse(tileUrl.replaceAll(RegExp(r'[{}]'), ''));
    return Uri(scheme: uri.scheme, host: uri.host, path: '/');
  }

  @override
  String toString() => 'BaseLayer($id)';
}

/// The parsed `base_layer.json`.
final class BaseLayers {
  BaseLayers({
    required this.format,
    required this.version,
    required List<BaseLayer> layers,
  }) : layers = List.unmodifiable(layers);

  /// The file's format (D13): always [supportedDataFormat].
  final int format;

  /// The data's revision (D13), which only goes up.
  final int version;

  /// In file order; never empty.
  final List<BaseLayer> layers;

  /// The first layer, which every map in the app uses (S03-8 AC7).
  BaseLayer get defaultLayer => layers.first;
}

/// What a layer id looks like: lowercase words joined by `_` or `-`, safe
/// as a folder name.
final layerIdPattern = RegExp(r'^[a-z0-9][a-z0-9_-]*$');

const _file = 'base_layer.json';

const _layerKeys = {
  'id',
  'name',
  'tileUrl',
  'minZoom',
  'maxNativeZoom',
  'tileSize',
  'attribution',
  'attributionUrl',
  'source',
  'retrieved',
};

/// Parses `base_layer.json` (S03-8 AC7, D13).
///
/// Throws a [FormatException] for anything but a format 1 file with a
/// positive integer `version` and a non-empty list of `layers`, each with
/// every field: a unique `id` matching [layerIdPattern], a `name`, an
/// `https` `tileUrl` holding `{z}`, `{x}` and `{y}`, whole `minZoom` (0 or
/// more) no greater than `maxNativeZoom` (at most 22), a positive
/// `tileSize`, an `attribution`, `https` `attributionUrl` and `source`, and
/// a real `retrieved` date. Unknown fields fail too, as in the other data
/// files.
BaseLayers parseBaseLayers(String json) {
  final Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException catch (e) {
    throw FormatException('$_file is not valid JSON: ${e.message}');
  }
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('$_file must be a JSON object');
  }
  final format = checkDataFormat(decoded, _file);
  final unknown = decoded.keys
      .where((k) => !const {'format', 'version', 'layers'}.contains(k))
      .toList();
  if (unknown.isNotEmpty) {
    throw FormatException('$_file: unknown field "${unknown.first}"');
  }
  final version = decoded['version'];
  if (version is! int || version < 1) {
    throw FormatException(
      '$_file "version" must be a positive integer, not $version',
    );
  }
  final list = decoded['layers'];
  if (list is! List<Object?> || list.isEmpty) {
    throw const FormatException('$_file "layers" must be a non-empty list');
  }
  final ids = <String>{};
  final layers = <BaseLayer>[];
  for (var i = 0; i < list.length; i++) {
    final layer = _parseLayer(list[i], i);
    if (!ids.add(layer.id)) {
      throw FormatException('Layer ${layer.id}: the id is repeated');
    }
    layers.add(layer);
  }
  return BaseLayers(format: format, version: version, layers: layers);
}

BaseLayer _parseLayer(Object? raw, int index) {
  if (raw is! Map<String, Object?>) {
    throw FormatException('Layer $index: must be an object');
  }
  final id = raw['id'];
  if (id is! String || !layerIdPattern.hasMatch(id)) {
    throw FormatException(
      'Layer $index: "id" must match ${layerIdPattern.pattern}',
    );
  }
  Never fail(String problem) => throw FormatException('Layer $id: $problem');

  final unknown = raw.keys.where((k) => !_layerKeys.contains(k)).toList();
  if (unknown.isNotEmpty) fail('unknown field "${unknown.first}"');
  for (final key in _layerKeys) {
    if (!raw.containsKey(key)) fail('"$key" is missing');
  }

  String text(String key) {
    final value = raw[key];
    if (value is! String || value.isEmpty || value.trim() != value) {
      fail('"$key" must be non-empty text with no surrounding spaces');
    }
    return value;
  }

  String https(String key) {
    final value = text(key);
    final uri = Uri.tryParse(value.replaceAll(RegExp(r'[{}]'), ''));
    if (!value.startsWith('https://') ||
        value.contains(RegExp(r'\s')) ||
        uri == null ||
        uri.host.isEmpty) {
      fail('"$key" must be an https:// address with no spaces');
    }
    return value;
  }

  int whole(String key, {required int min, int? max}) {
    final value = raw[key];
    if (value is! int || value < min || (max != null && value > max)) {
      fail(
        '"$key" must be a whole number from $min'
        '${max == null ? '' : ' to $max'}',
      );
    }
    return value;
  }

  final name = text('name');
  final tileUrl = https('tileUrl');
  for (final placeholder in const ['{z}', '{x}', '{y}']) {
    if (!tileUrl.contains(placeholder)) {
      fail('"tileUrl" must contain $placeholder');
    }
  }
  final minZoom = whole('minZoom', min: 0, max: 22);
  final maxNativeZoom = whole('maxNativeZoom', min: minZoom, max: 22);
  final tileSize = whole('tileSize', min: 1);
  final attribution = text('attribution');
  final attributionUrl = https('attributionUrl');
  final source = https('source');
  final retrievedText = raw['retrieved'];
  final retrieved = retrievedText is String
      ? parseIsoDate(retrievedText)
      : null;
  if (retrieved == null) fail('"retrieved" must be a real date (YYYY-MM-DD)');
  return BaseLayer(
    id: id,
    name: name,
    tileUrl: tileUrl,
    minZoom: minZoom,
    maxNativeZoom: maxNativeZoom,
    tileSize: tileSize,
    attribution: attribution,
    attributionUrl: attributionUrl,
    source: source,
    retrieved: retrieved,
  );
}
