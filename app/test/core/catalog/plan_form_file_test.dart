// S14-1: the plan form file's parser (core/catalog/plan_form_file.dart), on
// a small file written here; the bundled file's own tests are in
// pwd_885_bundled_test.dart.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/plan_form_file.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_form.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

typedef Json = Map<String, Object?>;

/// A small form: a box, its amount and a one-point field. [edit] changes the
/// decoded map before it is encoded.
String formFile([void Function(Json json)? edit]) {
  final json = <String, Object?>{
    'format': 1,
    'version': 3,
    'form': {
      'id': 'fixture',
      'number': 'FIX 1',
      'edition': '01/26',
      'code': 'FIX-1',
      'name': 'Fixture form',
      'publisher': 'Fixture publisher',
      'title': ['A fixture', 'For the Year(s)'],
      'footer': 'FIX 1 (01/26)',
      'pages': 1,
      'width': 612,
      'height': 792.0,
      'files': [
        {
          'name': 'Fixture, Word file',
          'url': 'https://forms.example/fixture.doc',
          'sha256': 'a' * 64,
          'retrieved': '2026-11-20',
        },
      ],
      'credit': 'Information courtesy Fixture',
      'terms': 'Fixture terms',
    },
    'parts': [
      {'key': 'part8.habitat', 'title': '1. HABITAT CONTROL'},
    ],
    'items': [
      {
        'key': 'habitat.brush',
        'part': 'part8.habitat',
        'activity': 'habitatControl',
        'title': 'Brush',
        'catalogKeys': ['brush_management'],
      },
    ],
    'anchors': [
      {
        'id': 1,
        'page': 1,
        'text': 'Brush',
        'place': [100, 50, 140, 60],
      },
      {
        'id': 2,
        'page': 1,
        'text': 'Acres:',
        'place': [200, 50, 230, 60],
      },
    ],
    'fields': <Object?>[
      {
        'n': 1,
        'kind': 'box',
        'item': 'habitat.brush',
        'key': 'habitat.brush.checked',
        'label': 'Brush',
        'target': {
          'fill': ['practice.catalogKey'],
        },
        'anchor': 1,
        'side': 'left',
        'place': [85, 50, 95, 60],
      },
      {
        'n': 2,
        'kind': 'blank',
        'item': 'habitat.brush',
        'key': 'habitat.brush.acres',
        'label': 'Acres:',
        'group': 'Size',
        'target': {
          'fill': ['practice.targetAmount'],
          'unit': 'acres',
          'unitOnForm': false,
          'catalogKeys': ['brush_management'],
        },
        'anchor': 2,
        'side': 'right',
        'place': [235, 48, 300, 61],
      },
      {
        'n': 3,
        'kind': 'hidden',
        'part': 'part8.habitat',
        'key': 'part8.habitat.help_3',
        'label': 'Help',
      },
    ],
    'shape': {
      'fields': 3,
      'sha256': 'b' * 64,
      'wording': ['', 'Brush Acres:', '', 'End'],
    },
  };
  edit?.call(json);
  return jsonEncode(json);
}

Json entry(Json json, String list, int i) =>
    (json[list]! as List<Object?>)[i]! as Json;

void main() {
  test('S14-1: a form file is read whole', () {
    final form = parsePlanForm(formFile());
    expect((form.version, form.id, form.edition), (3, 'fixture', '01/26'));
    expect((form.pages, form.width, form.height), (1, 612.0, 792.0));
    expect(form.sources.single.retrieved, DateTime.utc(2026, 11, 20));
    expect(form.items.single.activity, Activity.habitatControl);
    final [box, blank, hidden] = form.fields;
    expect(box.kind, PlanFormFieldKind.box);
    expect(box.item, same(form.items.single));
    expect(box.part, 'part8.habitat');
    expect(box.anchor, same(form.anchors.first));
    expect(box.side, AnchorSide.left);
    expect(box.place, const FormRect(85, 50, 95, 60));
    expect(box.target!.fill, [PlanField.practiceCatalogKey]);
    expect(blank.group, 'Size');
    expect(blank.target!.unit, PracticeUnit.acres);
    expect(blank.target!.unitOnForm, isFalse);
    expect(blank.target!.catalogKeys, ['brush_management']);
    expect((hidden.item, hidden.target, hidden.anchor), (null, null, null));
    expect((hidden.side, hidden.place), (null, null));
    expect(form.shape.wording, ['', 'Brush Acres:', '', 'End']);
  });

  test('S14-1: an answer beside a practice is read as its dates, notes or '
      'words', () {
    for (final words in PracticeWords.values) {
      final form = parsePlanForm(
        formFile(
          (json) => entry(json, 'fields', 1)['target'] = {'beside': words.name},
        ),
      );
      expect(form.fields[1].target!.beside, words);
      expect(form.fields[1].target!.fill, isEmpty);
    }
  });

  test("S14-1: a target naming what this build doesn't know fills nothing; "
      'the rest is read (D16)', () {
    for (final target in [
      {
        'fill': ['practice.somethingNew'],
      },
      {
        'fill': ['practice.targetAmount', 'practice.somethingNew'],
      },
      {'beside': 'somethingNew'},
      {
        'fill': ['practice.targetAmount'],
        'unit': 'furlongs',
      },
      <String, Object?>{},
    ]) {
      final form = parsePlanForm(
        formFile((json) => entry(json, 'fields', 1)['target'] = target),
      );
      expect(form.fields[1].target, isNull, reason: '$target');
      expect(form.fields[1].label, 'Acres:');
      expect(form.fields[0].target, isNotNull);
    }
  });

  test('S14-1: a malformed file is refused, naming what is wrong', () {
    final bad = <String, void Function(Json)>{
      'format': (j) => j['format'] = 2,
      '"id"': (j) => (j['form']! as Json)['id'] = ' ',
      '"sha256"': (j) => (j['shape']! as Json)['sha256'] = 'abc',
      '"part"': (j) => entry(j, 'items', 0)['part'] = 'part9',
      '"activity"': (j) => entry(j, 'items', 0)['activity'] = 'golf',
      'anchors 1 "id"': (j) => entry(j, 'anchors', 1)['id'] = 5,
      '"n" must be 2': (j) => entry(j, 'fields', 1)['n'] = 3,
      '"kind"': (j) => entry(j, 'fields', 0)['kind'] = 'list',
      '"item"': (j) => entry(j, 'fields', 0)['item'] = 'habitat.none',
      '"anchor"': (j) => entry(j, 'fields', 0)['anchor'] = 9,
      '"side"': (j) => entry(j, 'fields', 0).remove('side'),
      '"place"': (j) => entry(j, 'fields', 0).remove('place'),
      'a rectangle': (j) => entry(j, 'fields', 0)['place'] = [95, 50, 85, 60],
      'habitat.brush.checked is repeated': (j) =>
          entry(j, 'fields', 1)['key'] = 'habitat.brush.checked',
      'The shape is not of 2 fields': (j) =>
          (j['fields']! as List<Object?>).removeLast(),
    };
    for (final MapEntry(key: says, value: edit) in bad.entries) {
      expect(
        () => parsePlanForm(formFile(edit)),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains(says),
          ),
        ),
        reason: says,
      );
    }
    expect(() => parsePlanForm('{'), throwsFormatException);
    expect(() => parsePlanForm('[]'), throwsFormatException);
  });
}
