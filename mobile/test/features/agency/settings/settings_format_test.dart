import 'package:eguardimmo/features/agency/settings/widgets/settings_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SettingsFormat', () {
    test('rate écrit les points de base avec une décimale', () {
      expect(SettingsFormat.rate(0), '0,0');
      expect(SettingsFormat.rate(500), '5,0');
      expect(SettingsFormat.rate(850), '8,5');
      expect(SettingsFormat.rate(10000), '100,0');
    });

    test('parseRate lit virgule et point, sans flottant', () {
      expect(SettingsFormat.parseRate('10'), 1000);
      expect(SettingsFormat.parseRate('7,5'), 750);
      expect(SettingsFormat.parseRate('7.5'), 750);
      expect(SettingsFormat.parseRate(' 0,1 '), 10);
      expect(SettingsFormat.parseRate('100'), 10000);
    });

    test('parseRate refuse les taux hors plage ou mal formés', () {
      for (final text in ['', 'abc', '100,1', '101', '7,55', '-1', '1,']) {
        expect(SettingsFormat.parseRate(text), isNull, reason: text);
      }
    });

    test('parseIndex lit des centièmes', () {
      expect(SettingsFormat.parseIndex('145,27'), 14527);
      expect(SettingsFormat.parseIndex('145.3'), 14530);
      expect(SettingsFormat.parseIndex('145'), 14500);
    });

    test('parseIndex refuse les indices invalides', () {
      for (final text in ['', 'abc', '5,2', '1000', '145,271']) {
        expect(SettingsFormat.parseIndex(text), isNull, reason: text);
      }
    });

    test('index et corrections', () {
      expect(SettingsFormat.index(14527), '145,27');
      expect(SettingsFormat.index(14505), '145,05');
      expect(SettingsFormat.corrections(1), '1 champ à corriger.');
      expect(SettingsFormat.corrections(3), '3 champs à corriger.');
    });
  });
}
