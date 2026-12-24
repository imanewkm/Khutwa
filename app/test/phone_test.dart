import 'package:flutter_test/flutter_test.dart';
import 'package:khutwa/constants/phone.dart';

void main() {
  test('accepts and cleans real formats', () {
    expect(normalizePhone('06 12-34.56 78'), '0612345678');
    expect(normalizePhone('00212 612345678'), '+212612345678');
    expect(normalizePhone('٠٦١٢٣٤٥٦٧٨'), '0612345678');
    expect(normalizePhone('+33 6 12 34 56 78'), '+33612345678');
  });

  test('rejects incomplete or impossible numbers', () {
    for (final bad in ['', '123', '061234567', '+21261234567', '+2126123456789', 'maman', '06123abc78', '+0612345678']) {
      expect(normalizePhone(bad), isNull, reason: bad);
    }
  });
}
