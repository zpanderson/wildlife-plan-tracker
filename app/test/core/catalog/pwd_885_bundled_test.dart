// S14-1: the bundled plan form, assets/forms/pwd_885.json, against the
// PWD-888's file, the catalog and the database, and against the form's own
// wording as read off TPWD's pages by eye.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Table, TableInfo;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/catalog/plan_form_file.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/high_fence.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_form.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';

final text = File('assets/forms/pwd_885.json').readAsStringSync();
final json = jsonDecode(text) as Map<String, Object?>;
final form = parsePlanForm(text);
final report = parseFormDefinition(
  File('assets/forms/pwd_888.json').readAsStringSync(),
);
final catalog = parseCatalog(
  File('assets/catalog/practices.json').readAsStringSync(),
);

/// Every box and blank outside Part VIII, read off TPWD's pages: its kind,
/// its label and what it fills.
const outsidePart8 = {
  1: (
    'blank',
    'Wildlife Management Plan for the Year(s)',
    'plan.startYear plan.endYear',
  ),
  2: ('blank', 'Account Number:', 'account.accountNumber'),
  4: ('blank', 'Owner’s Name:', 'owner.name'),
  5: ('blank', 'Current mailing address:', 'owner.mailingStreet'),
  6: (
    'blank',
    'City, town, post office, state and zip code:',
    'owner.mailingCity owner.mailingState owner.mailingZip',
  ),
  7: ('blank', 'Phone number:', 'owner.phone'),
  8: ('blank', 'Tract Name:', 'property.name'),
  9: ('blank', 'Majority County:', 'property.county'),
  10: ('blank', 'Additional Counties (if any):', 'property.additionalCounties'),
  12: ('blank', 'Legal Description of Property:', 'property.legalDescription'),
  13: (
    'blank',
    'Location of Property (distance and direction from nearest town; specify highway/road numbers):',
    'property.locationDescription',
  ),
  14: ('box', 'Yes', 'property.highFence = yes'),
  15: ('box', 'No', 'property.highFence = no'),
  16: ('box', 'Partial: (Describe)', 'property.highFence = partial'),
  17: ('blank', 'Partial: (Describe)', 'property.highFenceNote'),
  18: ('blank', 'Total Acreage:', 'property.totalAcres'),
  19: ('blank', 'Ecoregion', 'property.ecoregion'),
  22: ('box', 'Cropland', ''),
  23: ('blank', 'Cropland', ''),
  24: ('box', 'Bottomland/Riparian', ''),
  25: ('blank', 'Bottomland/Riparian', ''),
  26: ('box', 'wetlands', ''),
  27: ('blank', 'wetlands', ''),
  28: ('box', 'Non-native Pasture', ''),
  29: ('blank', 'Non-native Pasture', ''),
  30: ('box', 'Native Pasture/Grassland', ''),
  31: ('blank', 'Native Pasture/Grassland', ''),
  32: ('box', 'timberlands', ''),
  33: ('blank', 'timberlands', ''),
  34: ('box', 'Native Range/Brush', ''),
  35: ('blank', 'Native Range/Brush', ''),
  36: ('box', 'Other (describe)', ''),
  37: ('blank', 'Other (describe)', ''),
  39: ('box', 'Deer', 'plan.targetSpecies = Deer'),
  40: ('box', 'turkey', 'plan.targetSpecies = Turkey'),
  41: ('box', 'quail', 'plan.targetSpecies = Quail'),
  42: ('box', 'songbirds', 'plan.targetSpecies = Songbirds'),
  43: ('box', 'waterfowl', 'plan.targetSpecies = Waterfowl'),
  44: ('box', 'doves', 'plan.targetSpecies = Doves'),
  45: ('box', 'bats', 'plan.targetSpecies = Bats'),
  46: ('box', 'Neotropical songbirds (List)', ''),
  47: ('blank', 'Neotropical songbirds (List)', 'plan.targetSpecies'),
  48: ('box', 'Reptiles (list)', ''),
  49: ('blank', 'Reptiles (list)', 'plan.targetSpecies'),
  50: ('box', 'Amphibians (list)', ''),
  51: ('blank', 'Amphibians (list)', 'plan.targetSpecies'),
  52: ('box', 'Small mammals (list)', ''),
  53: ('blank', 'Small mammals (list)', 'plan.targetSpecies'),
  54: ('box', 'Insects (list)', ''),
  55: ('blank', 'Insects (list)', 'plan.targetSpecies'),
  56: ('box', 'Identified species of concern (List)', ''),
  57: ('blank', 'Identified species of concern (List)', 'plan.targetSpecies'),
  58: ('box', 'Other (List)', ''),
  59: ('blank', 'Other (List)', 'plan.targetSpecies'),
  61: (
    'blank',
    'Describe the wildlife management goals (what you want the property to look like, or want to be able to do with it) and objectives (how you intend to achieve these goals) for this piece of property.',
    '',
  ),
  64: ('box', 'Habitat control', 'plan.activities = habitatControl'),
  65: (
    'box',
    'Provide supplemental supplies of water',
    'plan.activities = supplementalWater',
  ),
  66: ('box', 'Erosion control', 'plan.activities = erosionControl'),
  67: (
    'box',
    'Provide supplemental supplies of food',
    'plan.activities = supplementalFood',
  ),
  68: ('box', 'Predator control', 'plan.activities = predatorControl'),
  69: ('box', 'Provide shelters', 'plan.activities = supplementalShelter'),
  70: (
    'box',
    'Making census counts to determine population.',
    'plan.activities = census',
  ),
  71: ('box', 'Yes', ''),
  72: ('box', 'No', ''),
  73: ('box', 'Lease hunting', ''),
  74: ('box', 'Family/guests only', ''),
  75: ('box', 'Both', ''),
  77: ('blank', 'Year:', ''),
  78: ('blank', 'Bucks:', ''),
  79: ('blank', 'Does:', ''),
  80: ('blank', 'Year:', ''),
  81: ('blank', 'Bucks:', ''),
  82: ('blank', 'Does:', ''),
  83: ('blank', 'Year:', ''),
  84: ('blank', 'Bucks:', ''),
  85: ('blank', 'Does:', ''),
  87: (
    'blank',
    'Target Density for Pre-season Deer Population (fall density)',
    '',
  ),
  88: ('blank', 'Target Sex Ratio (does/buck):', ''),
  89: ('blank', 'Target Production (fawns/doe):', ''),
  90: (
    'blank',
    'Other (may be age, weight, antler measurements, browse conditions, etc.',
    '',
  ),
  91: (
    'blank',
    'Deer Harvest Strategy (numbers, types of deer to be harvested to achieve goals):',
    '',
  ),
  93: ('box', 'Yes', ''),
  94: ('box', 'No', ''),
  95: ('box', 'Yes', ''),
  96: ('box', 'No', ''),
  97: (
    'blank',
    'Name of wildlife property co-op/association, if YES is checked.',
    '',
  ),
  547: ('blank', 'Date', ''),
  551: ('blank', 'Date', ''),
  552: ('blank', 'Company', 'plan.preparer'),
  553: ('blank', 'Phone Number', ''),
};

/// The 40 one-point fields, which print nothing.
const hidden = {
  3,
  11,
  20,
  21,
  38,
  60,
  62,
  63,
  76,
  86,
  92,
  98,
  99,
  100,
  128,
  210,
  261,
  265,
  286,
  312,
  344,
  354,
  391,
  411,
  419,
  425,
  453,
  464,
  479,
  482,
  496,
  544,
  545,
  546,
  548,
  549,
  550,
  554,
  555,
  556,
};

/// Part VIII's field n is the PWD-888's field n - 74.
const part8Offset = 74;

/// A PWD-888 field's key without the form's own id before it.
String _keyOf(FormFieldDef field) =>
    field.fullKey.substring(report.form.length + 1);

/// The PWD-888's boxes and blanks of its Part IV: Word field number to kind,
/// key and label (null where the PWD-888's file has none of its own).
Map<int, (PlanFormFieldKind, String, String?)> reportPart4() => {
  for (final part in report.parts)
    if (part.key.startsWith('part4.'))
      for (final item in part.items)
        for (final field in report.allFields)
          if (_keyOf(field).startsWith('${item.key}.'))
            if (field.kind == FormFieldKind.choice)
              for (final option in field.options)
                option.wordField: (
                  PlanFormFieldKind.box,
                  '${_keyOf(field)}.${option.key}',
                  option.label,
                )
            else
              field.wordField!: (
                field.kind == FormFieldKind.check
                    ? PlanFormFieldKind.box
                    : PlanFormFieldKind.blank,
                _keyOf(field),
                field.label,
              ),
};

/// The targets as the file has them, unknown names and all.
Iterable<(int, Map<String, Object?>)> rawTargets() sync* {
  for (final field
      in (json['fields']! as List<Object?>).cast<Map<String, Object?>>()) {
    if (field['target'] case final Map<String, Object?> target) {
      yield (field['n']! as int, target);
    }
  }
}

void main() {
  Iterable<PlanFormField> printed() =>
      form.fields.where((f) => f.kind != PlanFormFieldKind.hidden);

  test('S14-1: 556 fields in Word order: 312 boxes, 204 blanks and 40 '
      'one-point fields, each with a label and a key of its own', () {
    int count(PlanFormFieldKind kind) =>
        form.fields.where((f) => f.kind == kind).length;
    expect(form.fields, hasLength(556));
    expect(count(PlanFormFieldKind.box), 312);
    expect(count(PlanFormFieldKind.blank), 204);
    expect({
      for (final f in form.fields)
        if (f.kind == PlanFormFieldKind.hidden) f.number,
    }, hidden);
    expect(
      [for (final f in form.fields) f.number],
      [for (var n = 1; n <= 556; n++) n],
    );
    expect(form.fields.where((f) => f.label.trim().isEmpty), isEmpty);
    expect({for (final f in form.fields) f.key}, hasLength(556));
    expect(form.fieldByKey('part2.total_acreage')?.number, 18);
    expect(form.fieldByKey('part2.none'), isNull);
  });

  test('S14-1: outside Part VIII each box and blank is what TPWD prints '
      'there, and fills what it says', () {
    expect({
      for (final f in printed())
        if (f.number <= 100 || f.number >= 544)
          f.number: (
            f.kind.name,
            f.label,
            [
              [for (final t in f.target?.fill ?? const <PlanField>[]) t.column]
                  .join(' '),
              ?f.target?.option,
            ].join(' = '),
          ),
    }, outsidePart8);
  });

  test("S14-1: Part VIII's boxes and blanks are the PWD-888's Part IV's, in "
      'order: same kind, key and label', () {
    final part4 = reportPart4();
    final part8 = {
      for (final f in printed())
        if (f.item != null) f.number - part8Offset: f,
    };
    expect(part8.keys.toSet(), part4.keys.toSet());
    for (final MapEntry(key: n, value: (kind, key, label)) in part4.entries) {
      final field = part8[n]!;
      expect(field.kind, kind, reason: '$n');
      expect(field.key, key, reason: '$n');
      if (label != null) expect(field.label, label, reason: '$n');
    }
  });

  test("S14-1: Part VIII's 58 items are the PWD-888's, with its "
      'catalogKeys', () {
    List<Object?> row(String key, String title, Activity? a, List<String> k) =>
        [key, title, a, k];
    expect(form.items, hasLength(58));
    expect(
      [
        for (final i in form.items)
          row(i.key, i.title, i.activity, i.catalogKeys),
      ],
      [
        for (final part in report.parts)
          if (part.key.startsWith('part4.'))
            for (final i in part.items)
              row(i.key, i.title, part.activity, i.catalogKeys),
      ],
    );
  });

  test('S14-1: every box and blank has an anchor, a side and a place on its '
      "anchor's page, and no two share a place", () {
    final page = FormRect(0, 0, form.width, form.height);
    bool inside(FormRect r) =>
        r.left >= page.left &&
        r.top >= page.top &&
        r.right <= page.right &&
        r.bottom <= page.bottom;
    final places = <(int, FormRect), int>{};
    for (final field in printed()) {
      final at = 'field ${field.number}';
      final anchor = field.anchor!;
      final place = field.place!;
      expect(anchor.page, inInclusiveRange(1, form.pages), reason: at);
      expect(inside(place) && inside(anchor.place), isTrue, reason: at);
      expect(
        places.putIfAbsent((anchor.page, place), () => field.number),
        field.number,
        reason: at,
      );
      final from = anchor.place;
      final middle = (place.top + place.bottom) / 2;
      expect(
        switch (field.side!) {
          // On the anchor's line, before or after it.
          AnchorSide.left =>
            place.right <= from.left &&
                middle > from.top &&
                middle < from.bottom,
          AnchorSide.right =>
            place.left >= from.right &&
                middle > from.top &&
                middle < from.bottom,
          AnchorSide.under => middle > from.bottom,
          AnchorSide.over => middle < from.top,
        },
        isTrue,
        reason: at,
      );
      expect(
        field.side == AnchorSide.left,
        field.kind == PlanFormFieldKind.box,
        reason: at,
      );
      if (field.kind == PlanFormFieldKind.box) {
        expect(place.width, inInclusiveRange(9, 12), reason: at);
        expect(place.height, inInclusiveRange(9, 12), reason: at);
      }
    }
    expect(
      {
        for (final f in printed())
          if (f.side == AnchorSide.under || f.side == AnchorSide.over)
            f.number: f.side,
      },
      {
        for (final n in [13, 61, 90, 91, 108]) n: AnchorSide.under,
        for (final n in [547, 551, 552, 553]) n: AnchorSide.over,
      },
    );
  });

  test("S14-1: each box's and blank's label is its anchor's wording", () {
    for (final field in printed()) {
      final label = comparableWording(field.label);
      final anchor = comparableWording(field.anchor!.text);
      expect(
        // A label over two lines has its last as its anchor, and a line can
        // hold a box's label and the next blank's.
        anchor.contains(label) ||
            label.contains(anchor) ||
            field.number == 61 && anchor.startsWith('mayuse'),
        isTrue,
        reason: '${field.number}: "${field.label}" at "${field.anchor!.text}"',
      );
    }
  });

  test("S14-1: every target's field is one the database has", () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final tables = <String, TableInfo<Table, Object?>>{
      'plan': db.planVersions,
      'property': db.properties,
      'account': db.appraisalAccounts,
      'owner': db.propertyOwners,
      'practice': db.plannedPractices,
    };
    for (final (n, target) in rawTargets()) {
      for (final name in (target['fill'] as List<Object?>? ?? const [])) {
        final [table, column] = (name! as String).split('.');
        final stored = column.replaceAllMapped(
          RegExp('[A-Z]'),
          (m) => '_${m[0]!.toLowerCase()}',
        );
        expect(tables[table]?.columnsByName, contains(stored), reason: '$n');
      }
    }
    // Every one of them was read: none is a name the app doesn't know.
    expect(
      form.fields.where((f) => f.target != null).map((f) => f.number),
      rawTargets().map((t) => t.$1),
    );
  });

  test('S14-1: every option and catalog key exists, and an amount is in its '
      "practice's own unit", () {
    final practices = {for (final p in catalog.practices) p.key: p};
    for (final field in form.fields) {
      final target = field.target;
      if (target == null) continue;
      final at = 'field ${field.number}';
      if (target.fill.contains(PlanField.planActivities)) {
        expect(
          Activity.values.asNameMap(),
          contains(target.option),
          reason: at,
        );
      }
      if (target.fill.contains(PlanField.propertyHighFence)) {
        expect(
          HighFence.values.asNameMap(),
          contains(target.option),
          reason: at,
        );
      }
      final item = field.item;
      final keys = target.catalogKeys.isEmpty
          ? item?.catalogKeys ?? const <String>[]
          : target.catalogKeys;
      expect(practices, allOf([for (final k in keys) contains(k)]), reason: at);
      // An amount, a tick and words belong to a practice of an item.
      if (target.beside != null ||
          target.fill.any((f) => f.column.startsWith('practice.'))) {
        expect(item, isNotNull, reason: at);
      }
      if (target.fill.contains(PlanField.practiceTargetAmount)) {
        expect(
          {for (final k in keys) practices[k]!.defaultUnit},
          {target.unit},
          reason: at,
        );
      } else {
        expect(target.unit, isNull, reason: at);
      }
    }
  });

  test('S14-1: each item with practices has one box that ticks them, and '
      '13 items have an amount', () {
    Map<String, List<int>> filling(PlanField target) {
      final out = <String, List<int>>{};
      for (final f in form.fields) {
        if (f.target?.fill.contains(target) ?? false) {
          (out[f.item!.key] ??= []).add(f.number);
        }
      }
      return out;
    }

    final ticks = filling(PlanField.practiceCatalogKey);
    expect(ticks.keys, [
      for (final i in form.items)
        if (i.catalogKeys.isNotEmpty) i.key,
    ]);
    expect(ticks.values.where((v) => v.length != 1), isEmpty);
    expect(filling(PlanField.practiceTargetAmount), {
      'habitat.prescribed_burning': [111],
      'habitat.range_enhancement': [115],
      'habitat.brush_management': [127],
      'habitat.fence_modification': [157, 159],
      'erosion.gully_shaping': [219],
      'water.watering_facilities': [for (var n = 314; n <= 332; n += 2) n],
      'food.food_plots': [349],
      'food.feeders_minerals': [371],
      'shelter.nest_boxes': [395, 397],
      'shelter.fence_line': [408],
      'shelter.hay_meadow': [418],
      'shelter.half_cutting': [436],
      'shelter.woody_plant': [444],
    });
    expect(
      [
        for (final f in form.fields)
          if (f.target?.unitOnForm == false) f.number,
      ],
      [349, 408, 444],
    );
  });

  test("S14-1: the shape's hash is of its wording, and the form tells "
      'itself from the PWD-888', () {
    expect(form.shape.wording, hasLength(557));
    expect(
      sha256
          .convert(
            utf8.encode(form.shape.wording.map(comparableWording).join('|')),
          )
          .toString(),
      form.shape.sha256,
    );
    expect(form.id, 'pwd885');
    expect(form.edition, '07/08');
    expect(form.footer, '${form.number} (${form.edition})');
    expect(form.pages, 10);
    expect(form.title, contains('Wildlife Management Plan for the Year(s)'));
    expect(report.number, isNot(form.number));
    expect(form.credit, report.source.credit);
    expect(form.sources, hasLength(2));
  });
}
