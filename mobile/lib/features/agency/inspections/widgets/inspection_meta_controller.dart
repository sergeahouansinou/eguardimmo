import 'package:flutter/material.dart';

import '../models/inspection.dart';
import '../models/inspection_commands.dart';

class SignatoryDraft({
  required final TextEditingController name,
  required final TextEditingController capacity,
  required var DateTime date,
}) {
  factory SignatoryDraft.of(Signatory signatory) => SignatoryDraft(
    name: TextEditingController(text: signatory.name),
    capacity: TextEditingController(text: signatory.capacity),
    date: signatory.date,
  );

  factory SignatoryDraft.blank(DateTime date, {String capacity = ''}) =>
      SignatoryDraft(
        name: TextEditingController(),
        capacity: TextEditingController(text: capacity),
        date: date,
      );

  void dispose() {
    name.dispose();
    capacity.dispose();
  }
}

/// État du formulaire des métadonnées d'un état des lieux, partagé par la
/// création et la correction d'un brouillon.
class InspectionMetaController({
  required final InspectionKind initialKind,
  required final DateTime initialDate,
  final InspectionPerformer initialPerformer = InspectionPerformer.agent,
  final List<Signatory> initialSignatories = const [],
  final bool? initialExitMatches,
  final bool kindLocked = false,
}) extends ChangeNotifier {
  static const maxSignatories = 10;

  late InspectionKind _kind = initialKind;
  late DateTime _date = initialDate;
  late InspectionPerformer _performer = initialPerformer;
  late bool? _exitMatches = initialExitMatches;
  late final List<SignatoryDraft> _signatories = [
    for (final signatory in initialSignatories) SignatoryDraft.of(signatory),
  ];

  InspectionKind get kind => _kind;
  DateTime get date => _date;
  InspectionPerformer get performer => _performer;
  bool? get exitMatches => _exitMatches;
  List<SignatoryDraft> get signatories => List.unmodifiable(_signatories);
  bool get canAddSignatory => _signatories.length < maxSignatories;

  void setKind(InspectionKind kind) {
    if (kindLocked || kind == _kind) return;
    _kind = kind;
    if (kind == InspectionKind.entry) _exitMatches = null;
    notifyListeners();
  }

  void setDate(DateTime date) {
    _date = date;
    notifyListeners();
  }

  void setPerformer(InspectionPerformer performer) {
    _performer = performer;
    notifyListeners();
  }

  void setExitMatches(bool? value) {
    _exitMatches = value;
    notifyListeners();
  }

  void addSignatory({String name = '', String capacity = ''}) {
    if (!canAddSignatory) return;
    _signatories.add(
      SignatoryDraft(
        name: TextEditingController(text: name),
        capacity: TextEditingController(text: capacity),
        date: _date,
      ),
    );
    notifyListeners();
  }

  void removeSignatory(SignatoryDraft draft) {
    if (_signatories.remove(draft)) {
      draft.dispose();
      notifyListeners();
    }
  }

  void replaceSignatories(List<Signatory> signatories) {
    for (final draft in _signatories) {
      draft.dispose();
    }
    _signatories
      ..clear()
      ..addAll(signatories.map(SignatoryDraft.of));
    notifyListeners();
  }

  /// Saisie incomplète : un signataire sans nom ou sans qualité n'est pas
  /// envoyé, il est signalé par la validation du formulaire.
  InspectionMeta toMeta() => InspectionMeta(
    kind: _kind,
    performedOn: _date,
    performer: _performer,
    exitMatchesEntry: _kind == InspectionKind.exit ? _exitMatches : null,
    signatories: [
      for (final draft in _signatories)
        Signatory(
          name: draft.name.text.trim(),
          capacity: draft.capacity.text.trim(),
          date: draft.date,
        ),
    ],
  );

  @override
  void dispose() {
    for (final draft in _signatories) {
      draft.dispose();
    }
    super.dispose();
  }
}
