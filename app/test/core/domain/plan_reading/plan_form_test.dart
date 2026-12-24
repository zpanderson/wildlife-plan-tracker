// S14-1: the plan form's model (core/domain/plan_reading/plan_form.dart).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_form.dart';

PlanFormField field(AnchorSide side, FormRect place) => PlanFormField(
  number: 1,
  kind: PlanFormFieldKind.blank,
  part: 'part1',
  key: 'part1.name',
  label: 'Name:',
  anchor: const PlanFormAnchor(
    id: 1,
    page: 1,
    text: 'Name:',
    place: FormRect(100, 50, 140, 60),
  ),
  side: side,
  place: place,
);

void main() {
  test('S14-1: wordings are compared by their letters and digits', () {
    expect(comparableWording('Owner’s  Name:'), 'ownersname');
    expect(comparableWording("OWNER'S NAME"), 'ownersname');
    expect(comparableWording('1.\tHabitat Control (3)'), '1habitatcontrol3');
    expect(comparableWording('\u2002 _:'), '');
  });

  test("S14-1: a field's place on another page keeps its distance from the "
      "anchor in units of the anchor's height", () {
    // The anchor is moved, twice as tall and a little wider than twice.
    const found = FormRect(300, 500, 384, 520);
    expect(
      field(AnchorSide.left, const FormRect(85, 50, 95, 60)).placeBeside(found),
      const FormRect(270, 500, 290, 520),
    );
    // Right of it, from where the anchor ends.
    expect(
      field(
        AnchorSide.right,
        const FormRect(145, 48, 200, 61),
      ).placeBeside(found),
      const FormRect(394, 496, 504, 522),
    );
    expect(
      field(
        AnchorSide.under,
        const FormRect(100, 65, 300, 78),
      ).placeBeside(found),
      const FormRect(300, 530, 700, 556),
    );
    expect(
      field(
        AnchorSide.over,
        const FormRect(90, 30, 300, 43),
      ).placeBeside(found),
      const FormRect(280, 460, 700, 486),
    );
  });

  test('S14-1: a target field is found by its table and column', () {
    expect(
      PlanField.fromColumn('property.totalAcres'),
      PlanField.propertyTotalAcres,
    );
    expect(PlanField.fromColumn('property.wildlifeAcres'), isNull);
  });
}
