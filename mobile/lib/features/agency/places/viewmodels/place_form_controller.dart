import 'package:flutter/material.dart';

import '../../properties/models/property.dart';
import '../models/address_text_parser.dart';
import '../models/place_draft.dart';

class PlaceFormController(final PlaceDraft initial) extends ChangeNotifier {
  late final name = TextEditingController(text: initial.name);
  late final line1 = TextEditingController(text: initial.line1);
  late final line2 = TextEditingController(text: initial.line2);
  late final postalCode = TextEditingController(text: initial.postalCode);
  late final city = TextEditingController(text: initial.city);
  late PropertyType type = initial.type;
  late String country = initial.country;
  bool tried = false;
  String? quickMessage;
  PlaceDraft? _before;

  List<TextEditingController> get _texts => [
    name,
    line1,
    line2,
    postalCode,
    city,
  ];

  void attach() {
    for (final controller in _texts) {
      controller.addListener(notifyListeners);
    }
  }

  PlaceDraft get draft => PlaceDraft(
    name: name.text,
    type: type,
    line1: line1.text,
    line2: line2.text,
    postalCode: postalCode.text,
    city: city.text,
    country: country,
  );

  Map<String, String> get shownProblems => tried ? draft.problems : const {};

  void markTried() {
    tried = true;
    notifyListeners();
  }

  void setType(PropertyType next) {
    type = next;
    notifyListeners();
  }

  void setCountry(String code) {
    country = code;
    notifyListeners();
  }

  void apply(PlaceDraft next) {
    name.text = next.name;
    line1.text = next.line1;
    line2.text = next.line2;
    postalCode.text = next.postalCode;
    city.text = next.city;
    type = next.type;
    country = next.country;
    notifyListeners();
  }

  void fill(PlaceDraft next, String message) {
    _before ??= draft;
    apply(next);
    quickMessage = message;
    notifyListeners();
  }

  bool paste(String raw) {
    final parsed = AddressTextParser.parse(raw, draft);
    if (parsed == null) return false;
    fill(parsed, 'Adresse découpée automatiquement.');
    return true;
  }

  void undo() {
    final before = _before;
    if (before == null) return;
    apply(before);
    quickMessage = null;
    _before = null;
    notifyListeners();
  }

  @override
  void dispose() {
    for (final controller in _texts) {
      controller.dispose();
    }
    super.dispose();
  }
}
