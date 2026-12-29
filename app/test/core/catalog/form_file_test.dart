// S06-2 AC2: the form file's parser (core/catalog/form_file.dart), on
// small files written here; the bundled file's own tests are in
// pwd_888_bundled_test.dart.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';

/// A small form file: one part, one item, a box with a detail, a choice
/// and a blank. [edit] changes the decoded map before it is encoded.
String formFile([void Function(Map<String, Object?> json)? edit]) {
  final json = <String, Object?>{
    'format': 1,
    'version': 3,
    'form': 'fixture',
    'number': 'FIX 1',
    'revision': '01/26',
    'source': {
      'name': 'Fixture publisher: Fixture form',
      'publisher': 'Fixture publisher',
      'title': 'Fixture form',
      'code': 'FIX-1',
      'url': 'https://forms.example/fixture.doc',
      'sha256': 'a' * 64,
      'retrieved': '2026-11-20',
      'credit': 'Information courtesy Fixture © 2001',
      'terms': 'Fixture terms',
    },
    'logo': {
      'asset': 'assets/forms/fixture_logo.png',
      'sha256': 'b' * 64,
      'pixels': [10, 20],
      'from': 'Fixture picture',
      'credit': 'Artwork courtesy Fixture © 2001',
    },
    'catalogNotOnForm': ['fixture_missing'],
    'parts': <Object?>[
      {
        'key': 'part4.habitat',
        'activity': 'habitatControl',
        'title': '1. FIXTURE CONTROL',
        'note': 'Check what you did.',
        'items': <Object?>[
          {
            'key': 'habitat.brush',
            'title': 'Brush.',
            'catalogKeys': ['brush_management'],
            'fields': <Object?>[
              {
                'key': 'checked',
                'kind': 'check',
                'wordField': 5,
                'fill': {'rule': 'workLogged'},
              },
              {
                'key': 'acres',
                'kind': 'text',
                'label': 'Acres:',
                'wordField': 6,
                'fill': {'rule': 'loggedAmount', 'unit': 'acres'},
              },
              {
                'key': 'mechanical',
                'kind': 'check',
                'label': 'Mechanical',
                'group': 'Method:',
                'wordField': 7,
                'carry': true,
                'fields': <Object?>[
                  {
                    'key': 'grubber',
                    'kind': 'check',
                    'label': 'grubber',
                    'wordField': 8,
                    'carry': true,
                  },
                ],
              },
              {
                'key': 'fertilized',
                'kind': 'choice',
                'label': 'Fertilized:',
                'carry': true,
                'options': [
                  {'key': 'yes', 'label': 'Yes', 'wordField': 9},
                  {'key': 'no', 'label': 'No', 'wordField': 10},
                ],
              },
              {
                'key': 'additional',
                'kind': 'longText',
                'label': 'Additional Information:',
                'wordField': 11,
                'carry': true,
                'fill': {'rule': 'workSummary'},
              },
            ],
          },
        ],
      },
    ],
  };
  edit?.call(json);
  return jsonEncode(json);
}

Map<String, Object?> _item(Map<String, Object?> json) {
  final part = (json['parts']! as List<Object?>).first! as Map<String, Object?>;
  return (part['items']! as List<Object?>).first! as Map<String, Object?>;
}

List<Object?> _fields(Map<String, Object?> json) =>
    _item(json)['fields']! as List<Object?>;

void main() {
  group('S06-2 AC2: the parser returns the form\'s domain types', () {
    test('S06-2 AC2: a small file reads into its parts, items and fields, '
        'with full keys, kinds, labels, carry, fill rules and options', () {
      final form = parseFormDefinition(formFile());
      expect(form.format, 1);
      expect(form.version, 3);
      expect(form.form, 'fixture');
      expect(form.number, 'FIX 1');
      expect(form.revision, '01/26');
      expect(form.source.retrieved, DateTime.utc(2026, 11, 20));
      expect(form.source.credit, 'Information courtesy Fixture © 2001');
      expect(form.logo!.asset, 'assets/forms/fixture_logo.png');
      expect((form.logo!.width, form.logo!.height), (10, 20));
      expect(form.catalogNotOnForm, ['fixture_missing']);
      final part = form.parts.single;
      expect(part.activity, Activity.habitatControl);
      expect(part.note, 'Check what you did.');
      final item = part.items.single;
      expect(item.catalogKeys, ['brush_management']);
      expect(
        [for (final f in form.allFields) f.fullKey],
        [
          'fixture.habitat.brush.checked',
          'fixture.habitat.brush.acres',
          'fixture.habitat.brush.mechanical',
          'fixture.habitat.brush.mechanical.grubber',
          'fixture.habitat.brush.fertilized',
          'fixture.habitat.brush.additional',
        ],
      );
      final acres = form.fieldByKey('fixture.habitat.brush.acres')!;
      expect(acres.kind, FormFieldKind.text);
      expect(acres.maxLength, formTextMaxLength);
      expect(acres.fill!.known, FillRuleName.loggedAmount);
      expect(acres.fill!.unit, 'acres');
      expect(acres.carry, isFalse);
      final mechanical = form.fieldByKey('fixture.habitat.brush.mechanical')!;
      expect(mechanical.group, 'Method:');
      expect(mechanical.carry, isTrue);
      expect(mechanical.maxLength, isNull);
      final choice = form.fieldByKey('fixture.habitat.brush.fertilized')!;
      expect(choice.kind, FormFieldKind.choice);
      expect(
        [for (final o in choice.options) (o.key, o.label, o.wordField)],
        [('yes', 'Yes', 9), ('no', 'No', 10)],
      );
      expect(choice.wordField, isNull);
      final additional = form.fieldByKey('fixture.habitat.brush.additional')!;
      expect(additional.kind, FormFieldKind.longText);
      expect(additional.maxLength, formLongTextMaxLength);
    });

    test('S06-2 AC2: a file with "format" 2 is refused', () {
      expect(
        () => parseFormDefinition(formFile((json) => json['format'] = 2)),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('"format" is 2'),
          ),
        ),
      );
    });

    test('S06-2 AC2: a field of a kind this build doesn\'t know is read and '
        'kept as its label, left for the user', () {
      final form = parseFormDefinition(
        formFile((json) {
          _fields(json).add({
            'key': 'sketch',
            'kind': 'drawing',
            'label': 'Sketch the pasture:',
            'wordField': 12,
          });
        }),
      );
      final field = form.fieldByKey('fixture.habitat.brush.sketch')!;
      expect(field.kind, FormFieldKind.unknown);
      expect(field.kindName, 'drawing');
      expect(field.label, 'Sketch the pasture:');
      expect(field.maxLength, isNull);
      expect(field.fill, isNull);
    });

    test('S06-2 AC2: a fill rule this build doesn\'t know is read and fills '
        'nothing (no known rule)', () {
      final form = parseFormDefinition(
        formFile((json) {
          (_fields(json)[1]! as Map<String, Object?>)['fill'] = {
            'rule': 'droneSurvey',
            'unit': 'acres',
          };
        }),
      );
      final fill = form.fieldByKey('fixture.habitat.brush.acres')!.fill!;
      expect(fill.name, 'droneSurvey');
      expect(fill.known, isNull);
    });

    test('S06-2 AC2: a known rule whose parameters can\'t be read fills '
        'nothing', () {
      final form = parseFormDefinition(
        formFile((json) {
          (_fields(json)[1]! as Map<String, Object?>)['fill'] = {
            'rule': 'loggedAmount',
          };
        }),
      );
      final fill = form.fieldByKey('fixture.habitat.brush.acres')!.fill!;
      expect(fill.name, 'loggedAmount');
      expect(fill.known, isNull);
    });

    test('S06-2 AC2: each fill rule\'s parameters are read', () {
      final form = parseFormDefinition(
        formFile((json) {
          _fields(json).addAll([
            {
              'key': 'date_a',
              'kind': 'text',
              'wordField': 13,
              'fill': {'rule': 'workDate', 'number': 2},
            },
            {
              'key': 'feeders',
              'kind': 'text',
              'wordField': 14,
              'fill': {'rule': 'featureCount', 'featureType': 'feeder'},
            },
            {
              'key': 'part2',
              'kind': 'check',
              'wordField': 15,
              'fill': {'rule': 'anyChecked', 'activity': 'census'},
            },
            {
              'key': 'warm',
              'kind': 'check',
              'wordField': 16,
              'fill': {
                'rule': 'workLogged',
                'catalogKeys': ['food_plots_warm_season'],
              },
            },
            {
              'key': 'general',
              'kind': 'longText',
              'wordField': 17,
              'fill': {'rule': 'workSummary', 'scope': 'activity'},
            },
          ]);
        }),
      );
      FillRule fill(String key) =>
          form.fieldByKey('fixture.habitat.brush.$key')!.fill!;
      expect(fill('date_a').known, FillRuleName.workDate);
      expect(fill('date_a').number, 2);
      expect(fill('feeders').featureType, 'feeder');
      expect(fill('part2').activity, Activity.census);
      expect(fill('warm').catalogKeys, ['food_plots_warm_season']);
      expect(fill('general').scope, 'activity');
    });

    test("S07-14 AC1: the census rules' parameters are read: "
        "`observedFrom`'s `from`, `harvestHas`'s `what`; without one, the "
        'rule is kept and fills nothing', () {
      final form = parseFormDefinition(
        formFile((json) {
          _fields(json).addAll([
            for (final (i, (key, fill)) in [
              ('species', {'rule': 'censusSpecies'}),
              ('route_length', {'rule': 'routeLength'}),
              ('visibility', {'rule': 'routeVisibility'}),
              ('summary', {'rule': 'censusSummary'}),
              ('feeders', {'rule': 'observedFrom', 'from': 'feeder'}),
              ('deer', {'rule': 'harvestHas', 'what': 'deer'}),
              ('nowhere', {'rule': 'observedFrom'}),
              ('nothing', {'rule': 'harvestHas', 'what': ''}),
            ].indexed)
              {'key': key, 'kind': 'text', 'wordField': 20 + i, 'fill': fill},
          ]);
        }),
      );
      FillRule fill(String key) =>
          form.fieldByKey('fixture.habitat.brush.$key')!.fill!;
      expect(fill('species').known, FillRuleName.censusSpecies);
      expect(fill('route_length').known, FillRuleName.routeLength);
      expect(fill('visibility').known, FillRuleName.routeVisibility);
      expect(fill('summary').known, FillRuleName.censusSummary);
      expect(fill('feeders').known, FillRuleName.observedFrom);
      expect(fill('feeders').from, 'feeder');
      expect(fill('deer').known, FillRuleName.harvestHas);
      expect(fill('deer').what, 'deer');
      expect(fill('nowhere').name, 'observedFrom');
      expect(fill('nowhere').known, isNull);
      expect(fill('nothing').known, isNull);
    });

    // S10-3 (2026-12-22, D85): version 3's rules are read the same way.
    test("S07-14 AC3: the bundled form read with v0.6.0's list of rules "
        'parses; each census and detail rule is kept by name and known to '
        'none, the rest as before', () {
      const v060 = {
        FillRuleName.workLogged,
        FillRuleName.loggedAmount,
        FillRuleName.workDates,
        FillRuleName.workDate,
        FillRuleName.featureCount,
        FillRuleName.workSummary,
        FillRuleName.anyChecked,
        FillRuleName.year,
        FillRuleName.accounts,
        FillRuleName.ownerNames,
        FillRuleName.ownerStreet,
        FillRuleName.ownerCityStateZip,
        FillRuleName.ownerPhone,
        FillRuleName.propertyName,
        FillRuleName.propertyCounty,
        FillRuleName.propertyAdditionalCounties,
        FillRuleName.attachments,
      };
      expect(FillRuleName.values.length - v060.length, 16);
      final text = File('assets/forms/pwd_888.json').readAsStringSync();
      final old = parseFormDefinition(text, rules: v060);
      final now = parseFormDefinition(text);
      expect(old.version, 5);
      const newer = {
        'censusSpecies',
        'routeLength',
        'routeVisibility',
        'censusSummary',
        'observedFrom',
        'harvestHas',
        'detailChecked',
        'detailText',
        'detailChoice',
        'detailSum',
        'detailEach',
        'amountWhere',
        'largestAmount',
        // S13-2.
        'featureAny',
        'placesAmount',
        // S17-8.
        'boxTargetSpecies',
      };
      var kept = 0;
      for (final field in old.allFields) {
        final fill = field.fill;
        if (fill == null) continue;
        if (newer.contains(fill.name)) {
          kept++;
          expect(fill.known, isNull, reason: field.fullKey);
        } else {
          expect(
            fill.known,
            now.fieldByKey(field.fullKey)!.fill!.known,
            reason: field.fullKey,
          );
        }
      }
      expect(kept, 23 + 205 + 5 + 1);
    });

    test('S10-3: the detail rules\' parameters are read, and an item\'s '
        '`placeBy`; a rule missing one it needs, or with a condition or '
        'options it can\'t read, is kept and fills nothing', () {
      const when = {
        'detail': 'brush.method',
        'options': ['dozer'],
      };
      const readable = {
        'checked_by': {
          'rule': 'detailChecked',
          'details': ['brush.method', 'hog.method'],
          'options': ['dozer', 'chain'],
          'catalogKeys': ['brush_management'],
        },
        'any_answer': {
          'rule': 'detailChecked',
          'details': ['brush.pattern'],
        },
        'listed': {
          'rule': 'detailText',
          'details': ['brush.rate'],
          'when': when,
        },
        'pair': {'rule': 'detailChoice', 'detail': 'fence_line.initial'},
        'sum': {'rule': 'detailSum', 'detail': 'half_cutting.cuts'},
        'each': {
          'rule': 'detailEach',
          'detail': 'food_plot.crops',
          'with': ['amount', 'date', 'weather'],
        },
        'where': {'rule': 'amountWhere', 'unit': 'miles', 'when': when},
        'largest': {'rule': 'largestAmount', 'unit': 'acres'},
        'any_on_map': {'rule': 'featureAny', 'featureType': 'batHouse'},
        'places_measured': {'rule': 'placesAmount', 'unit': 'acres'},
        'places_counted': {
          'rule': 'placesAmount',
          'featureType': 'blindOrStand',
        },
      };
      const unreadable = {
        'no_details': {'rule': 'detailChecked'},
        'bad_options': {
          'rule': 'detailChecked',
          'details': ['brush.method'],
          'options': <String>[],
        },
        'bad_details': {
          'rule': 'detailText',
          'details': ['brush.rate', 1],
        },
        'no_detail': {'rule': 'detailChoice'},
        'two_details': {
          'rule': 'detailSum',
          'details': ['half_cutting.cuts', 'brush.rate'],
        },
        'bad_when': {
          'rule': 'detailEach',
          'detail': 'food_plot.crops',
          'when': {'detail': 'brush.method'},
        },
        'no_unit': {'rule': 'amountWhere', 'when': when},
        'no_unit_either': {'rule': 'largestAmount'},
        'any_of_what': {'rule': 'featureAny'},
        'places_of_what': {'rule': 'placesAmount'},
        'places_of_both': {
          'rule': 'placesAmount',
          'unit': 'acres',
          'featureType': 'foodPlot',
        },
      };
      final form = parseFormDefinition(
        formFile((json) {
          final fields = _fields(json);
          for (final MapEntry(:key, value: fill) in {
            ...readable,
            ...unreadable,
          }.entries) {
            fields.add({
              'key': key,
              'kind': 'text',
              'wordField': fields.length + 20,
              'fill': fill,
            });
          }
          final part =
              (json['parts']! as List<Object?>).first! as Map<String, Object?>;
          final item =
              (part['items']! as List<Object?>).first! as Map<String, Object?>;
          item['placeBy'] = {'detail': 'riparian.where', 'option': 'wetland'};
        }),
      );
      FillRule fill(String key) =>
          form.fieldByKey('fixture.habitat.brush.$key')!.fill!;
      for (final MapEntry(:key, value: json) in readable.entries) {
        expect(fill(key).known?.name, json['rule'], reason: key);
      }
      for (final MapEntry(:key, value: json) in unreadable.entries) {
        expect(fill(key).name, json['rule'], reason: key);
        expect(fill(key).known, isNull, reason: key);
      }
      expect(fill('checked_by').details, ['brush.method', 'hog.method']);
      expect(fill('checked_by').options, ['dozer', 'chain']);
      expect(fill('checked_by').catalogKeys, ['brush_management']);
      expect(fill('any_answer').options, isEmpty);
      expect(fill('listed').when!.detail, 'brush.method');
      expect(fill('listed').when!.options, ['dozer']);
      expect(fill('pair').details, ['fence_line.initial']);
      expect(fill('each').withAmount, isTrue);
      expect(fill('each').withDate, isTrue);
      expect(fill('sum').withDate, isFalse);
      expect(fill('where').unit, 'miles');
      final place = form.allItems.first.placeBy!;
      expect((place.detail, place.option), ('riparian.where', 'wetland'));
    });

    test('S06-2 AC2: a file with no "logo" entry is read with no logo', () {
      final form = parseFormDefinition(formFile((json) => json.remove('logo')));
      expect(form.logo, isNull);
      expect(form.parts, hasLength(1));
    });

    test('S06-2 AC2: a file with no "layout" yet is read with none, and one '
        'with a "layout" is read too (its types came with S06-10, whose '
        'AC14 tests the reading)', () {
      expect(formFile(), isNot(contains('"layout"')));
      final without = parseFormDefinition(formFile());
      expect(without.parts, hasLength(1));
      expect(without.layout, isNull);
      final withLayout = parseFormDefinition(
        formFile(
          (json) => json['layout'] = {
            'page': {'width': 612, 'height': 792, 'top': 72, 'bottom': 720},
            'footer': <Object?>[],
            'blocks': <Object?>[],
          },
        ),
      );
      expect(withLayout.parts, hasLength(1));
      expect(withLayout.layout, isNotNull);
      expect(withLayout.layout!.blocks, isEmpty);
    });

    test('S06-2 AC2: no "catalogNotOnForm" reads as an empty list', () {
      final form = parseFormDefinition(
        formFile((json) => json.remove('catalogNotOnForm')),
      );
      expect(form.catalogNotOnForm, isEmpty);
    });

    for (final (what, edit) in <(String, void Function(Map<String, Object?>))>[
      (
        'a malformed key',
        (json) {
          (_fields(json).first! as Map<String, Object?>)['key'] = 'Checked';
        },
      ),
      (
        'a key with a dot inside a field\'s segment',
        (json) {
          (_fields(json).first! as Map<String, Object?>)['key'] = 'a.b';
        },
      ),
      (
        'a repeated key',
        (json) {
          _fields(json).add({'key': 'acres', 'kind': 'text', 'wordField': 20});
        },
      ),
      (
        'a choice with no options',
        (json) {
          _fields(json)
              .add({'key': 'empty', 'kind': 'choice', 'options': <Object?>[]});
        },
      ),
      (
        'a source with no SHA-256',
        (json) {
          (json['source']! as Map<String, Object?>).remove('sha256');
        },
      ),
      (
        'a source retrieved on no real date',
        (json) {
          (json['source']! as Map<String, Object?>)['retrieved'] = '2026-02-30';
        },
      ),
      (
        'a part of an unknown activity',
        (json) {
          ((json['parts']! as List<Object?>).first!
                  as Map<String, Object?>)['activity'] =
              'beekeeping';
        },
      ),
      ('a version below 1', (json) => json['version'] = 0),
      (
        'a wordField of 0',
        (json) {
          (_fields(json).first! as Map<String, Object?>)['wordField'] = 0;
        },
      ),
    ]) {
      test('S06-2 AC2: $what is refused', () {
        expect(
          () => parseFormDefinition(formFile(edit)),
          throwsFormatException,
        );
      });
    }

    test('S06-2 AC2: well-formed keys are lowercase letters, digits, "_", '
        '"-" and dots', () {
      expect(
        isWellFormedFormKey('pwd888.habitat.brush_management.m-44'),
        isTrue,
      );
      expect(isWellFormedFormKey('pwd888..habitat'), isFalse);
      expect(isWellFormedFormKey('pwd888.Habitat'), isFalse);
      expect(isWellFormedFormKey('pwd888.habitat '), isFalse);
      expect(isWellFormedFormKey(''), isFalse);
    });

    test('S06-2 AC2: the parser imports only dart: and relative files, so '
        'the layout generator under tool/ can use it', () {
      final import = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''');
      final seen = <String>{};
      void visit(String path) {
        if (!seen.add(File(path).absolute.path)) return;
        for (final line in File(path).readAsLinesSync()) {
          final uri = import.firstMatch(line)?[1];
          if (uri == null || uri.startsWith('dart:')) continue;
          expect(uri, isNot(startsWith('package:')), reason: '$path: $uri');
          visit(File(path).parent.uri.resolve(uri).toFilePath());
        }
      }

      visit('lib/core/catalog/form_file.dart');
      expect(seen, hasLength(greaterThan(2)));
    });
  });

  group('S06-4: item_for is reserved for the answers (design 6.4, Q228)', () {
    Map<String, Object?> firstPart(Map<String, Object?> json) =>
        (json['parts']! as List<Object?>).first! as Map<String, Object?>;
    Map<String, Object?> firstItem(Map<String, Object?> json) =>
        (firstPart(json)['items']! as List<Object?>).first!
            as Map<String, Object?>;

    for (final key in ['item_for', 'item_for.habitat', 'item_former']) {
      test('S06-4: a part key "$key" is refused', () {
        expect(
          () => parseFormDefinition(
            formFile((json) => firstPart(json)['key'] = key),
          ),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              contains('reserved'),
            ),
          ),
        );
      });

      test('S06-4: an item key "$key" is refused', () {
        expect(
          () => parseFormDefinition(
            formFile((json) => firstItem(json)['key'] = key),
          ),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              contains('reserved'),
            ),
          ),
        );
      });
    }

    test('S06-4: a key with item_for later on, or a field named so, is '
        'read', () {
      final form = parseFormDefinition(
        formFile((json) {
          firstItem(json)['key'] = 'habitat.item_for';
          ((firstItem(json)['fields']! as List<Object?>).first!
                  as Map<String, Object?>)['key'] =
              'item_for';
        }),
      );
      expect(form.allItems.first.key, 'habitat.item_for');
      expect(isReservedFormKey('habitat.item_for'), isFalse);
      expect(isReservedFormKey('item_for'), isTrue);
    });
  });
}
