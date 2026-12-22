import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:eguardimmo/features/agency/tenants/import/models/import_settings.dart';
import 'package:eguardimmo/features/agency/tenants/import/models/workbook.dart';
import 'package:eguardimmo/features/agency/tenants/import/services/csv_reader.dart';
import 'package:eguardimmo/features/agency/tenants/import/services/import_row_parser.dart';
import 'package:eguardimmo/features/agency/tenants/import/services/spreadsheet_reader.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _bytes(String text) => Uint8List.fromList(utf8.encode(text));

ImportSettings _settings({int firstRow = 2}) => ImportSettings(
  sheet: 'Locataires',
  firstRow: firstRow,
  name: 'A',
  firstName: 'B',
  email: 'C',
  phone: 'D',
  address: 'E',
);

void main() {
  group('CSV', () {
    test('détecte le point-virgule, les guillemets et le BOM', () {
      final book = CsvReader.read(
        Uint8List.fromList([
          0xEF,
          0xBB,
          0xBF,
          ...utf8.encode('Nom;Prénom\r\n"Dupont; fils";"Jean ""JP"""\r\n'),
        ]),
      );
      expect(book.isCsv, isTrue);
      expect(book.sheets.single.rows, [
        ['Nom', 'Prénom'],
        ['Dupont; fils', 'Jean "JP"'],
      ]);
    });

    test('virgule et tabulation', () {
      expect(CsvReader.read(_bytes('a,b\n1,2')).sheets.single.rows[1], [
        '1',
        '2',
      ]);
      expect(CsvReader.read(_bytes('a\tb\n1\t2')).sheets.single.rows[1], [
        '1',
        '2',
      ]);
    });

    test('Windows-1252 quand l’UTF-8 est invalide', () {
      final book = CsvReader.read(
        Uint8List.fromList([...latin1.encode('Nom;Prénom\nÉlise;Zoé')]),
      );
      expect(book.sheets.single.rows[1], ['Élise', 'Zoé']);
    });

    test('une cellule multiligne entre guillemets reste une cellule', () {
      final rows = CsvReader.parse('a;b\n"x\ny";z', ';');
      expect(rows[1], ['x\ny', 'z']);
    });
  });

  group('SpreadsheetReader', () {
    test('refuse un fichier vide, trop gros ou d’un autre type', () {
      expect(
        () => SpreadsheetReader.read(Uint8List(0), 'a.csv'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            'Le fichier est vide.',
          ),
        ),
      );
      expect(
        () => SpreadsheetReader.read(
          Uint8List(SpreadsheetReader.maxBytes + 1),
          'a.csv',
        ),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            'Le fichier dépasse 5 Mo.',
          ),
        ),
      );
      expect(
        () => SpreadsheetReader.read(_bytes('x'), 'a.pdf'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            'Choisissez un fichier XLSX ou CSV.',
          ),
        ),
      );
    });

    test('un XLSX qui n’en est pas un est refusé', () {
      for (final bytes in [
        _bytes('pas un zip du tout'),
        Uint8List.fromList([0x50, 0x4B, 0x03, 0x04, 1, 2, 3]),
      ]) {
        expect(
          () => SpreadsheetReader.read(bytes, 'a.xlsx'),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              'Ce fichier n’est pas un classeur XLSX valide.',
            ),
          ),
        );
      }
    });

    test('un classeur réel : feuilles, textes partagés, nombres, vides', () {
      final book = SpreadsheetReader.read(
        File('test/fixtures/files/locataires.xlsx').readAsBytesSync(),
        'locataires.xlsx',
      );
      expect(book.sheets.map((s) => s.name), ['Locataires', 'Archive']);
      final rows = book.named('locataires')!.rows;
      expect(rows[0], ['Nom', 'Prénom', 'E-mail', 'Téléphone', 'Adresse']);
      expect(rows[1][3], '+33 6 12 40 18 77');
      expect(rows[1][4], '12 rue des Lilas, 69003 Lyon');
      expect(rows[2][3], '612401877');
      expect(rows[3].every((cell) => cell.isEmpty), isTrue);
      expect(rows[4][0], 'Lefèvre & Fils');
      expect(book.named('Archive')!.rows[1], ['Ancien']);
      expect(book.named('Absente'), isNull);
    });
  });

  group('lecture des lignes', () {
    WorkbookSheet sheet(List<List<String>> rows) =>
        WorkbookSheet('Locataires', rows);

    test('lignes vides ignorées, numéros de ligne du fichier conservés', () {
      final parsed = ImportRowParser.parse(
        sheet([
          ['Nom', 'Prénom', 'E-mail', 'Téléphone', 'Adresse'],
          ['Kadja', 'Samson', 'skadja@exemple.fr', '+33 6 12 40 18 77', ''],
          ['', '', '', '', ''],
          [
            'Lefèvre',
            'Mathieu',
            '',
            '',
            '3 chemin des Pins 69110 Sainte-Foy-lès-Lyon',
          ],
        ]),
        _settings(),
      );
      expect(parsed.problems, isEmpty);
      expect(parsed.rows.map((r) => r.line), [2, 4]);
      expect(parsed.rows.last.address, (
        line1: '3 chemin des Pins',
        postalCode: '69110',
        city: 'Sainte-Foy-lès-Lyon',
      ));
      expect(parsed.rows.first.toJson('FR'), {
        'kind': 'person',
        'last_name': 'Kadja',
        'first_name': 'Samson',
        'language': 'fr',
        'contact_points': [
          {'type': 'email', 'value': 'skadja@exemple.fr', 'primary': true},
          {'type': 'phone', 'value': '+33 6 12 40 18 77', 'primary': true},
        ],
      });
      expect(
        ImportRowParser.countLines(
          sheet([
            ['h'],
            ['Kadja'],
            [''],
            ['Bamba'],
          ]),
          _settings(),
        ),
        2,
      );
    });

    test('règles de cellule : nom, e-mail, téléphone, chevrons, formules', () {
      final parsed = ImportRowParser.parse(
        sheet([
          ['Nom', '', 'E-mail'],
          ['', '', 'a@b.fr'],
          ['Nom', '', 'pas-un-email'],
          ['Nom', '', '', 'abc'],
          ['<b>', '', ''],
          ['=SOMME(A1)', '', ''],
          ['Nom', '', '', '', 'rue sans code postal'],
        ]),
        _settings(firstRow: 1),
      );
      final titles = {for (final p in parsed.problems) p.line: p.title};
      expect(titles[1], 'E-mail : « E-mail » n’est pas une adresse valide');
      expect(titles[2], 'Nom : le nom est obligatoire.');
      expect(
        titles[3],
        'E-mail : « pas-un-email » n’est pas une adresse valide',
      );
      expect(titles[4], 'Téléphone : « abc » n’est pas un numéro valide');
      expect(titles[5], 'Nom : les caractères < et > ne sont pas autorisés.');
      expect(
        titles[6],
        'Nom : une valeur ne peut pas commencer par =, +, - ou @ (formule de tableur).',
      );
      expect(
        titles[7],
        'Adresse : « rue sans code postal » doit indiquer la rue, le code postal et la ville',
      );
      expect(
        parsed.problems.firstWhere((p) => p.line == 1).hint,
        ImportRowParser.headerHint,
      );
    });

    test('aucune ligne et plus de 500 lignes', () {
      expect(
        ImportRowParser.parse(
          sheet([
            ['Nom'],
          ]),
          _settings(),
        ).fatal,
        'Le fichier ne contient aucun locataire à partir de la ligne 2.',
      );
      final many = [
        ['Nom'],
        for (var i = 0; i < 501; i++) ['Nom$i'],
      ];
      expect(
        ImportRowParser.parse(sheet(many), _settings()).fatal,
        'Le fichier dépasse 500 lignes : découpez-le en plusieurs fichiers.',
      );
      expect(
        ImportRowParser.parse(
          sheet([
            ['Nom'],
            for (var i = 0; i < 500; i++) ['Nom$i'],
          ]),
          _settings(),
        ).fatal,
        isNull,
      );
    });
  });
}
