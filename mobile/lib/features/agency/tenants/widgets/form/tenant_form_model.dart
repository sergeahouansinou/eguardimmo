import 'package:flutter/material.dart';

import '../../../../../core/services/attachment_picker.dart';
import '../../models/tenant_form_rules.dart';
import '../../models/tenant_form_values.dart';
import '../../models/tenant_party.dart';

/// État vivant du formulaire locataire : champs de saisie, choix, erreurs
/// affichées après une tentative d'envoi et accélérateurs de saisie.
class TenantFormModel(final TenantFormValues initial, {final String note = ''})
    extends ChangeNotifier {
  late final firstName = TextEditingController(text: initial.firstName);
  late final lastName = TextEditingController(text: initial.lastName);
  late final company = TextEditingController(text: initial.companyName);
  late final siren = TextEditingController(text: initial.siren);
  late final birth = TextEditingController(text: initial.birth);
  late final profession = TextEditingController(text: initial.profession);
  late final email = TextEditingController(text: initial.email);
  late final phone = TextEditingController(text: initial.phone);
  late final line1 = TextEditingController(text: initial.line1);
  late final postalCode = TextEditingController(text: initial.postalCode);
  late final city = TextEditingController(text: initial.city);
  late final idNumber = TextEditingController(text: initial.idNumber);

  late PartyKind kind = initial.kind;
  late TenantLanguage language = initial.language;
  late IdentifierScheme scheme = initial.scheme;
  bool invite = true;
  bool details = false;
  bool duplicateAccepted = false;
  bool tried = false;
  PickedAttachment? scan;
  Map<TenantField, String> errors = const {};
  TenantFormValues? _before;
  PickedAttachment? _beforeScan;
  String? quickMessage;
  final String savedNote = note;

  List<TextEditingController> get _controllers => [
    firstName,
    lastName,
    company,
    siren,
    birth,
    profession,
    email,
    phone,
    line1,
    postalCode,
    city,
    idNumber,
  ];

  TenantFormValues get values => TenantFormValues(
    kind: kind,
    language: language,
    firstName: firstName.text,
    lastName: lastName.text,
    companyName: company.text,
    siren: siren.text,
    birth: birth.text,
    profession: profession.text,
    email: email.text,
    phone: phone.text,
    line1: line1.text,
    postalCode: postalCode.text,
    city: city.text,
    scheme: scheme,
    idNumber: idNumber.text,
  );

  void listenToText() {
    for (final controller in _controllers) {
      controller.addListener(_onText);
    }
  }

  void _onText() {
    if (tried) errors = _check();
    notifyListeners();
  }

  DateTime Function() clock = DateTime.now;
  bool creation = true;
  bool duplicateShown = false;

  Map<TenantField, String> _check() => TenantFormRules.validate(
    values,
    today: clock(),
    invite: invite,
    duplicateShown: duplicateShown,
    duplicateAccepted: duplicateAccepted,
    creation: creation,
  );

  bool validate() {
    tried = true;
    errors = _check();
    notifyListeners();
    return errors.isEmpty;
  }

  void change(void Function() edit) {
    edit();
    if (tried) errors = _check();
    notifyListeners();
  }

  void setKind(PartyKind value) => change(() {
    kind = value;
    duplicateAccepted = false;
  });

  void apply(
    TenantFormValues next, {
    required String message,
    PickedAttachment? attach,
  }) {
    if (_before == null) {
      _before = values;
      _beforeScan = scan;
    }
    if (attach != null) scan = attach;
    kind = next.kind;
    firstName.text = next.firstName;
    lastName.text = next.lastName;
    company.text = next.companyName;
    birth.text = next.birth;
    email.text = next.email;
    phone.text = next.phone;
    line1.text = next.line1;
    postalCode.text = next.postalCode;
    city.text = next.city;
    idNumber.text = next.idNumber;
    quickMessage = message;
    notifyListeners();
  }

  void undoQuickFill() {
    final before = _before;
    if (before == null) return;
    final previousScan = _beforeScan;
    apply(before, message: '');
    scan = previousScan;
    quickMessage = null;
    _before = null;
    _beforeScan = null;
    notifyListeners();
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller
        ..removeListener(_onText)
        ..dispose();
    }
    super.dispose();
  }
}
