import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/domain/address_lookup.dart';
import '../../core/domain/property_details_input.dart';
import '../../core/platform/address_lookup.dart';
import '../../core/widgets/system_bar.dart';

/// The address lookup check's texts (S04-1 AC9, Q171). Debug builds only,
/// so they are the developer's words, not the app's.
abstract final class LookupCheckTexts {
  static const title = 'Address lookup check';
  static const entry = 'Address lookup check';
  static const intro =
      'Debug builds only (S04-1). Shows what this phone\'s address lookup '
      'returns for an address, exactly as received, before any rule reads '
      'it.';
  static const street = 'Street address';
  static const city = 'City';
  static const state = 'State';
  static const zip = 'ZIP';
  static const texasBox = "Search within Texas (a property's address)";
  static const lookUp = 'Look up';
  static const copy = 'Copy all';
  static const copied = 'Copied';
  static const noQuery =
      'Not looked up: the street needs at least 6 characters and two '
      'words.';
  static const noChecks = 'No lookups yet.';

  static String androidVersion(int? sdk) => sdk == null
      ? 'Android version: unknown'
      : 'Android version: ${androidRelease(sdk)} (API $sdk)';
  static String available(bool? available) =>
      'isAvailable(): ${available ?? 'checking'}';
}

/// The Android release of API level [sdk]: 33 is "13".
String androidRelease(int sdk) => switch (sdk) {
  >= 36 => '${sdk - 20}',
  35 => '15',
  34 => '14',
  33 => '13',
  32 => '12L',
  31 => '12',
  30 => '11',
  29 => '10',
  28 => '9',
  27 => '8.1',
  26 => '8.0',
  25 => '7.1',
  24 => '7.0',
  _ => 'older than 7.0',
};

/// One lookup the check made: what was typed, the query, the box, how long
/// `find` took and what it gave.
final class LookupCheck {
  const LookupCheck({
    required this.typed,
    required this.query,
    required this.withinTexas,
    required this.available,
    this.elapsed,
    this.result,
  });

  final Address typed;

  /// Null when [lookupQuery] gave none, so nothing was asked.
  final String? query;
  final bool withinTexas;

  /// `isAvailable()` just before the lookup.
  final bool available;
  final Duration? elapsed;
  final AddressLookupResult? result;
}

String _value(Object? value) => value == null ? '(none)' : '"$value"';

String _number(double? value) => value == null ? '(none)' : '$value';

/// [check] as plain text, as the screen shows it and "Copy all" copies it:
/// the query, the time taken, and each place's parts and point as received.
/// Then what S04-1's rules would suggest from them, for comparison.
List<String> describeLookupCheck(LookupCheck check) {
  final typed = check.typed;
  final lines = [
    'Typed: street ${_value(typed.street)}, city ${_value(typed.city)}, '
        'state ${_value(typed.state)}, ZIP ${_value(typed.zip)}',
    'isAvailable(): ${check.available}',
  ];
  final query = check.query;
  if (query == null) return [...lines, LookupCheckTexts.noQuery];
  lines
    ..add('Query: "$query"')
    ..add('Within: ${check.withinTexas ? 'the Texas box' : 'no box'}');
  final elapsed = check.elapsed;
  if (elapsed != null) lines.add('Took: ${elapsed.inMilliseconds} ms');
  switch (check.result) {
    case null:
      lines.add('Looking up...');
    case AddressLookupUnavailable():
      lines.add('Result: unavailable (an error, no signal or a timeout)');
    case AddressLookupFound(:final places):
      lines.add('Result: ${places.length} places');
      for (final (i, place) in places.indexed) {
        lines.addAll([
          'Place ${i + 1}:',
          '  number (getSubThouroughfare): ${_value(place.streetNumber)}',
          '  street (getThouroughfare): ${_value(place.streetName)}',
          '  city (getLocality): ${_value(place.city)}',
          '  county (getSubAdminArea): ${_value(place.county)}',
          '  state (getAdminArea): ${_value(place.state)}',
          '  ZIP (getPostalCode): ${_value(place.postalCode)}',
          '  country (getCountryCode): ${_value(place.countryCode)}',
          '  latitude: ${_number(place.latitude)}',
          '  longitude: ${_number(place.longitude)}',
          '  address line 0: ${_value(place.addressLine)}',
          '  state as a code (usStateCode): '
              '${_value(usStateCode(place.state ?? ''))}',
        ]);
      }
      final suggestions = suggestionsFrom(
        places,
        typed: typed,
        keepPoints: check.withinTexas,
      );
      lines.add(
        'Suggestions by the rules (keepPoints: ${check.withinTexas}): '
        '${suggestions.length}',
      );
      for (final suggestion in suggestions) {
        final point = suggestion.point;
        lines.add(
          '  ${suggestion.address.oneLine}'
          '${point == null ? ', no point' : ', point ${point.latitude}, '
                    '${point.longitude}'}',
        );
      }
  }
  return lines;
}

/// The address lookup check (S04-1 AC9, Q171): four address fields and
/// "Look up". Shows the phone's Android version and `isAvailable()`, and
/// for each lookup the query, the time `find` took and every place as
/// received. Debug builds only: reached from About when
/// `debugChecksProvider` is true, and a release build has no route to it.
class AddressLookupCheckScreen extends ConsumerStatefulWidget {
  const AddressLookupCheckScreen({super.key});

  @override
  ConsumerState<AddressLookupCheckScreen> createState() =>
      _AddressLookupCheckScreenState();
}

class _AddressLookupCheckScreenState
    extends ConsumerState<AddressLookupCheckScreen> {
  final _street = TextEditingController();
  final _city = TextEditingController();
  final _state = TextEditingController(text: defaultAddressState);
  final _zip = TextEditingController();
  var _withinTexas = true;
  bool? _available;
  var _busy = false;

  /// The lookups made, newest first.
  final _checks = <LookupCheck>[];

  @override
  void initState() {
    super.initState();
    _checkAvailable();
  }

  Future<void> _checkAvailable() async {
    final available = await ref.read(addressLookupProvider).isAvailable();
    if (mounted) setState(() => _available = available);
  }

  @override
  void dispose() {
    _street.dispose();
    _city.dispose();
    _state.dispose();
    _zip.dispose();
    super.dispose();
  }

  Future<void> _lookUp() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final lookup = ref.read(addressLookupProvider);
    final typed = Address(
      street: _street.text,
      city: _city.text,
      state: _state.text,
      zip: _zip.text,
    );
    final query = lookupQuery(
      street: _street.text,
      city: _city.text,
      state: _state.text,
      zip: _zip.text,
    );
    final withinTexas = _withinTexas;
    setState(() => _busy = true);
    final available = await lookup.isAvailable();
    var check = LookupCheck(
      typed: typed,
      query: query,
      withinTexas: withinTexas,
      available: available,
    );
    if (query != null) {
      final stopwatch = Stopwatch()..start();
      final result = await lookup.find(
        query,
        within: withinTexas ? texasLookupBounds : null,
      );
      stopwatch.stop();
      check = LookupCheck(
        typed: typed,
        query: query,
        withinTexas: withinTexas,
        available: available,
        elapsed: stopwatch.elapsed,
        result: result,
      );
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _available = available;
      _checks.insert(0, check);
    });
  }

  String _report(int? sdk) => [
    LookupCheckTexts.androidVersion(sdk),
    LookupCheckTexts.available(_available),
    for (final (i, check) in _checks.reversed.indexed) ...[
      '',
      'Lookup ${i + 1}',
      ...describeLookupCheck(check),
    ],
  ].join('\n');

  Future<void> _copy(int? sdk) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: _report(sdk)));
    messenger.showSnackBar(
      const SnackBar(content: Text(LookupCheckTexts.copied)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sdk = ref.watch(androidSdkVersionProvider).value;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text(LookupCheckTexts.title),
        actions: [
          IconButton(
            tooltip: LookupCheckTexts.copy,
            onPressed: () => _copy(sdk),
            icon: const Icon(Icons.copy),
          ),
        ],
      ),
      body: ListView(
        padding: padAboveSystemBar(
          context,
          const EdgeInsets.fromLTRB(16, 16, 16, 32),
        ),
        children: [
          const Text(LookupCheckTexts.intro),
          const SizedBox(height: 12),
          Text(
            LookupCheckTexts.androidVersion(sdk),
            key: const ValueKey('lookup-check-android'),
          ),
          Text(
            LookupCheckTexts.available(_available),
            key: const ValueKey('lookup-check-available'),
          ),
          const SizedBox(height: 16),
          _field(_street, LookupCheckTexts.street),
          _field(_city, LookupCheckTexts.city),
          _field(_state, LookupCheckTexts.state),
          _field(_zip, LookupCheckTexts.zip),
          CheckboxListTile(
            value: _withinTexas,
            onChanged: (value) => setState(() => _withinTexas = value ?? true),
            title: const Text(LookupCheckTexts.texasBox),
            contentPadding: EdgeInsets.zero,
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _busy ? null : _lookUp,
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            child: const Text(LookupCheckTexts.lookUp),
          ),
          if (_busy) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(),
          ],
          const SizedBox(height: 16),
          if (_checks.isEmpty) const Text(LookupCheckTexts.noChecks),
          for (final (i, check) in _checks.indexed)
            Card(
              key: ValueKey('lookup-check-${_checks.length - i}'),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SelectableText(
                  [
                    'Lookup ${_checks.length - i}',
                    ...describeLookupCheck(check),
                  ].join('\n'),
                  style: textTheme.bodySmall,
                ),
              ),
            ),
        ],
      ),
    );
  }

  static Widget _field(TextEditingController controller, String label) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
        ),
      );
}
