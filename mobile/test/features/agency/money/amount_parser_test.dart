import 'package:eguardimmo/features/agency/money/models/amount_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('FCFA : entiers seulement', () {
    expect(AmountParser.parse('150 000', currency: 'XOF'), 150000);
    expect(AmountParser.parse('1500,5', currency: 'XOF'), isNull);
    expect(AmountParser.parse('', currency: 'XOF'), isNull);
  });

  test('euro : centimes sans flottant', () {
    expect(AmountParser.parse('850', currency: 'EUR'), 85000);
    expect(AmountParser.parse('850,5', currency: 'EUR'), 85050);
    expect(AmountParser.parse('1\u00a0250.05', currency: 'EUR'), 125005);
    expect(AmountParser.parse('0,07', currency: 'EUR'), 7);
    expect(AmountParser.parse('1,234', currency: 'EUR'), isNull);
    expect(AmountParser.parse('abc', currency: 'EUR'), isNull);
  });

  test('format réaffichable', () {
    expect(AmountParser.format(85050, currency: 'EUR'), '850,50');
    expect(AmountParser.format(7, currency: 'EUR'), '0,07');
    expect(AmountParser.format(150000, currency: 'XOF'), '150000');
  });
}
