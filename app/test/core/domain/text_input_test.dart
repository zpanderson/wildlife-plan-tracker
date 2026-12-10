// core/domain/text_input.dart: the counter's text (S06-9 AC1).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/text_input.dart';

void main() {
  test('S06-9 AC1: the counter reads the characters, then the limit with its '
      'comma, as the error writes it', () {
    expect(characterCounterText(12, 2000), '12/2,000');
    expect(characterCounterText(0, 2000), '0/2,000');
    expect(characterCounterText(2001, 2000), '2,001/2,000');
    expect(characterCounterText(5, 200), '5/200');
    expect(tooLongMessage(2000), 'Use 2,000 characters or fewer');
  });
}
