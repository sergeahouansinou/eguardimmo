import 'package:eguardimmo/core/models/money.dart';

String eur(int cents) => Money(cents, 'EUR').text;
