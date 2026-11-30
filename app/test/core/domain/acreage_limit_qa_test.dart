// QA round 5, S02-8 AC1 as built: acreageErrors' two blocking rules (PLN-14,
// NFR-15 as the owner refined it on 2026-11-30: data validations block), on
// the AC1 table and the edges around it.
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/property_input.dart';

const _cant = "Wildlife acres can't be more than total acres";
const _required = 'Enter the total acres';
const _positive = 'Enter a number greater than 0';
const _decimals = 'Use at most 2 decimal places';
const _tooLarge = 'Use 10,000,000 or less';

void _expectErrors(List<(String, String, String?, String?)> rows) {
  for (final (total, wildlife, totalError, wildlifeError) in rows) {
    final errors = acreageErrors(totalAcres: total, wildlifeAcres: wildlife);
    final reason = 'total "$total", wildlife "$wildlife"';
    expect(errors.total, totalError, reason: reason);
    expect(errors.wildlife, wildlifeError, reason: reason);
  }
}

void main() {
  test('QA S02-8 AC1: the table as written in the backlog', () {
    _expectErrors([
      ('', '', null, null),
      ('800', '', null, null),
      ('800', '800', null, null),
      ('800', '900', null, _cant),
      ('1,250', '1,250.01', null, _cant),
      ('', '50', _required, null),
      ('abc', '50', _positive, null),
      ('800', '0', null, _positive),
    ]);
    expect(totalAcresRequiredMessage, _required);
  });

  test('QA S02-8 AC1: the limit is strict to the hundredth: equal in any format is fine, one hundredth more is not', () {
    _expectErrors([
      ('1,250', '1250', null, null),
      ('1,250', '1,250.00', null, null),
      ('1250.5', '1,250.50', null, null),
      ('800', '800.01', null, _cant),
      ('800', '799.99', null, null),
      ('0.01', '0.01', null, null),
      ('0.01', '0.02', null, _cant),
      (' 800 ', ' 900 ', null, _cant),
      ('10,000,000', '10,000,000', null, null),
      ('10,000,000', '9,999,999.99', null, null),
    ]);
  });

  test('QA S02-8 AC1: "entered" means any text: a wildlife value that is itself wrong still needs a total, and both errors show', () {
    _expectErrors([
      ('', '0', _required, _positive),
      ('', '-5', _required, _positive),
      ('', 'abc', _required, _positive),
      ('', '1.005', _required, _decimals),
      ('', '10,000,000.01', _required, _tooLarge),
      // Blank or a lone comma is no value, on either side.
      ('', '   ', null, null),
      ('', ',', null, null),
      (' ', '50', _required, null),
      (',', '50', _required, null),
      (',,', ' 50 ', _required, null),
    ]);
  });

  test('QA S02-8 AC1: a wrong total gets its own error and wildlife acres aren\'t compared with it', () {
    _expectErrors([
      ('0', '50', _positive, null),
      ('-0', '50', _positive, null),
      ('-800', '900', _positive, null),
      ('1.005', '1', _decimals, null),
      ('10,000,000.01', '50', _tooLarge, null),
      ('abc', '', _positive, null),
      ('0', '', _positive, null),
    ]);
  });

  test('QA S02-8 AC1: wildlife acres\' own errors come before the limit', () {
    _expectErrors([
      ('800', '-900', null, _positive),
      ('800', '900.005', null, _decimals),
      ('10,000,000', '10,000,000.01', null, _tooLarge),
      ('800', 'abc', null, _positive),
    ]);
  });
}
