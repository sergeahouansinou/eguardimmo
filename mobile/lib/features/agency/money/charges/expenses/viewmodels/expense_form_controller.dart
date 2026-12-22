import 'package:flutter/widgets.dart';

import '../../../../../../core/services/api_exception.dart';
import '../../../../../../core/state/idempotent_writes.dart';
import '../../../../../../core/utils/api_error_text.dart';
import '../../common/models/charges_choices.dart';
import '../../common/models/charges_enums.dart';
import '../models/expense.dart';
import '../models/expense_draft.dart';
import '../models/expense_input.dart';

/// État du formulaire de saisie : le brouillon, les champs de texte, les lots
/// du bien et le dernier raccourci de remplissage (annulable).
class ExpenseFormController(
  final ChargesChoices choices,
  final DateTime today,
  final Future<List<UnitChoice>> Function(String propertyId) _unitsOf,
  final Future<Expense?> Function() _latest, {
  required final bool thirdParty,
}) extends ChangeNotifier {
  static const statementKey = 'expense.co_ownership';

  final draft = ExpenseDraft();
  final payee = TextEditingController();
  final reference = TextEditingController();
  final total = TextEditingController();
  final tax = TextEditingController();
  final recoverable = TextEditingController();

  List<UnitChoice> units = const [];
  String? unitsError;
  String? proofError;
  bool tried = false;
  bool detailsOpen = false;
  WriteRefused? refused;
  String? quickMessage;
  bool quickFailed = false;
  ExpenseDraft? _snapshot;
  bool _disposed = false;

  String get currency => choices.currency;

  List<ExpenseSettlement> get settlements => [
    if (thirdParty) ExpenseSettlement.trust,
    if (thirdParty) ExpenseSettlement.ownFundsAdvance,
    ExpenseSettlement.paidByOwner,
  ];

  void useDefaultSettlement() => draft.settlement = settlements.first;

  TermChoice? get statementCategory => choices.categories
      .where((c) => c.semanticKey == statementKey)
      .firstOrNull;

  List<TermChoice> get paymentCategories => [
    for (final c in choices.categories)
      if (c.semanticKey != statementKey) c,
  ];

  bool get canSubmit => !draft.isStatement || statementCategory != null;

  ExpenseDraftErrors get errors {
    final base = tried
        ? draft.validate(currency, today)
        : ExpenseDraftErrors.none;
    final missingStatement = draft.isStatement && statementCategory == null;
    return ExpenseDraftErrors(
      property: base.property,
      unit: base.unit,
      category: missingStatement
          ? 'Le type « relevé du syndic » n’existe pas dans le catalogue.'
          : base.category,
      payee: base.payee,
      documentOn: base.documentOn,
      paidOn: base.paidOn,
      period: base.period,
      total: base.total,
      tax: base.tax,
      recoverable: base.recoverable,
      rubric: base.rubric,
      settlement: base.settlement,
      document: base.document,
    ).withRefusal(refused);
  }

  int get missing => draft.missingRequired();

  bool get proofRequired => draft.needsDocument(currency);

  void edit(void Function(ExpenseDraft draft) change) {
    change(draft);
    refused = null;
    notifyListeners();
  }

  void setKind(ExpenseKind kind) {
    if (draft.kind == kind) return;
    draft.kind = kind;
    draft.categoryId = kind == ExpenseKind.coOwnershipStatement
        ? statementCategory?.id
        : null;
    draft.unitId = null;
    refused = null;
    notifyListeners();
  }

  Future<void> chooseProperty(String id) async {
    draft.propertyId = id;
    draft.unitId = null;
    units = const [];
    unitsError = null;
    refused = null;
    notifyListeners();
    try {
      final loaded = await _unitsOf(id);
      if (draft.propertyId == id) units = loaded;
    } on ApiException catch (error) {
      if (draft.propertyId == id) unitsError = ApiErrorText.of(error);
    }
    _notifyIfAlive();
  }

  void setRecoverable(bool value) {
    draft.recoverable = value;
    if (!value) {
      draft.rubric = null;
      recoverable.clear();
      draft.recoverableAmount = '';
    }
    refused = null;
    notifyListeners();
  }

  void openDetails() {
    detailsOpen = true;
    notifyListeners();
  }

  void attachProof(ExpenseDocument document, {String? message}) {
    _remember();
    draft.document = document;
    proofError = null;
    quickMessage = message;
    quickFailed = false;
    refused = null;
    notifyListeners();
  }

  void removeProof() {
    proofError = null;
    edit((draft) => draft.document = null);
  }

  void rejectProof(String message) {
    proofError = message;
    notifyListeners();
  }

  void say(String message, {bool failed = false}) {
    quickMessage = message;
    quickFailed = failed;
    notifyListeners();
  }

  /// Reprend le bien, le type et le bénéficiaire de la dernière dépense.
  Future<void> repeatLatest() async {
    try {
      final latest = await _latest();
      if (_disposed) return;
      if (latest == null) {
        say('Aucune dépense précédente à reprendre.');
        return;
      }
      _remember();
      draft.kind = ExpenseKind.payment;
      draft.categoryId =
          paymentCategories.any((c) => c.id == latest.categoryTermId)
          ? latest.categoryTermId
          : null;
      draft.payee = latest.payeeLabel ?? '';
      payee.text = draft.payee;
      quickMessage = 'Dernière dépense reprise : bien, type et bénéficiaire.';
      quickFailed = false;
      refused = null;
      notifyListeners();
      if (choices.properties.any((p) => p.id == latest.propertyId)) {
        await chooseProperty(latest.propertyId);
      }
    } on ApiException catch (error) {
      say(ApiErrorText.of(error), failed: true);
    }
  }

  void undoQuick() {
    final snapshot = _snapshot;
    if (snapshot == null) return;
    draft
      ..kind = snapshot.kind
      ..propertyId = snapshot.propertyId
      ..unitId = snapshot.unitId
      ..categoryId = snapshot.categoryId
      ..payee = snapshot.payee
      ..document = snapshot.document;
    payee.text = draft.payee;
    _snapshot = null;
    quickMessage = null;
    notifyListeners();
  }

  void _remember() => _snapshot = draft.copy();

  bool get canUndo => _snapshot != null && quickMessage != null && !quickFailed;

  ExpenseInput? submit() {
    tried = true;
    refused = null;
    notifyListeners();
    if (!canSubmit || draft.validate(currency, today).any) return null;
    return draft.toInput(currency);
  }

  void refuse(WriteRefused value) {
    refused = value;
    notifyListeners();
  }

  void _notifyIfAlive() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final c in [payee, reference, total, tax, recoverable]) {
      c.dispose();
    }
    super.dispose();
  }
}
