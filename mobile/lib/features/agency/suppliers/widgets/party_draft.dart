import 'package:flutter/material.dart';

import '../../../../core/utils/validators.dart';
import '../models/supplier_party.dart';

/// Saisie d'une nouvelle partie : champs et validations locales. Le serveur
/// reste l'autorité.
class PartyDraft() {
  PartyKind kind = PartyKind.company;
  final companyName = TextEditingController();
  final firstName = TextEditingController();
  final lastName = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final line1 = TextEditingController();
  final postalCode = TextEditingController();
  final city = TextEditingController();
  final country = TextEditingController();

  static final RegExp _countryCode = RegExp(r'^[A-Za-z]{2}$');

  bool get _addressTouched =>
      line1.text.trim().isNotEmpty ||
      postalCode.text.trim().isNotEmpty ||
      city.text.trim().isNotEmpty;

  String get emailKey => 'contact_points.0.value';

  String get phoneKey => email.text.trim().isEmpty
      ? 'contact_points.0.value'
      : 'contact_points.1.value';

  NewParty toNewParty() => NewParty(
    kind: kind,
    companyName: companyName.text.trim(),
    firstName: firstName.text.trim(),
    lastName: lastName.text.trim(),
    email: email.text.trim(),
    phone: phone.text.trim(),
    line1: line1.text.trim(),
    postalCode: postalCode.text.trim(),
    city: city.text.trim(),
    country: country.text.trim().toUpperCase(),
  );

  String? validateCompany(String? value) => kind == PartyKind.company
      ? Validators.required(
          value,
          message: 'Le nom de la société est obligatoire.',
        )
      : null;

  String? validateLastName(String? value) => kind == PartyKind.person
      ? Validators.required(value, message: 'Le nom est obligatoire.')
      : null;

  String? validateEmail(String? value) =>
      (value ?? '').trim().isEmpty ? null : Validators.email(value);

  String? validatePhone(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    return text.replaceAll(RegExp(r'[^0-9]'), '').length < 6
        ? 'Numéro de téléphone invalide'
        : null;
  }

  String? validateLine1(String? value) => _addressTouched
      ? Validators.required(value, message: 'Saisissez l’adresse.')
      : null;

  String? validateCity(String? value) => _addressTouched
      ? Validators.required(value, message: 'Saisissez la ville.')
      : null;

  String? validateCountry(String? value) =>
      _addressTouched && !_countryCode.hasMatch((value ?? '').trim())
      ? 'Saisissez le code du pays sur 2 lettres (ex. FR).'
      : null;

  void dispose() {
    for (final controller in [
      companyName,
      firstName,
      lastName,
      email,
      phone,
      line1,
      postalCode,
      city,
      country,
    ]) {
      controller.dispose();
    }
  }
}
