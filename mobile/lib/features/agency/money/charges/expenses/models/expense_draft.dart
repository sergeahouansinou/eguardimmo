import '../../../../../../core/state/idempotent_writes.dart';
import '../../../models/amount_parser.dart';
import '../../common/models/charges_enums.dart';
import 'expense_input.dart';

/// Messages de validation d'une saisie : un message par champ en erreur.
class const ExpenseDraftErrors({
  final String? property,
  final String? unit,
  final String? category,
  final String? payee,
  final String? documentOn,
  final String? paidOn,
  final String? period,
  final String? total,
  final String? tax,
  final String? recoverable,
  final String? rubric,
  final String? settlement,
  final String? document,
}) {
  static const none = ExpenseDraftErrors();

  bool get any => [
    property,
    unit,
    category,
    payee,
    documentOn,
    paidOn,
    period,
    total,
    tax,
    recoverable,
    rubric,
    settlement,
    document,
  ].any((message) => message != null);

  /// Les messages du serveur complètent ceux de la saisie, sans les remplacer.
  ExpenseDraftErrors withRefusal(WriteRefused? refused) {
    if (refused == null) return this;
    String? server(String name) => refused.fieldErrors[name]?.firstOrNull;
    return ExpenseDraftErrors(
      property: property ?? server('property_id'),
      unit: unit ?? server('unit_id'),
      category: category ?? server('category_term_id'),
      payee: payee ?? server('payee_label'),
      documentOn: documentOn ?? server('document_on'),
      paidOn: paidOn ?? server('paid_on'),
      period: period ?? server('service_from') ?? server('service_to'),
      total: total ?? server('total_gross'),
      tax: tax ?? server('tax_amount'),
      recoverable: recoverable ?? server('recoverable_amount'),
      rubric: rubric ?? server('recoverable_rubric'),
      settlement: settlement ?? server('settlement'),
      document: document ?? server('document'),
    );
  }
}

/// Saisie en cours d'une dépense. Les textes restent des textes tant que la
/// saisie n'est pas envoyée : les montants ne deviennent des entiers en unités
/// mineures qu'à la lecture, jamais un décimal.
class ExpenseDraft() {
  static const dateMessage =
      'Les dates de la pièce, du service ou du paiement sont incohérentes.';

  ExpenseKind kind = ExpenseKind.payment;
  String? propertyId;
  String? unitId;
  String? categoryId;
  String? rubric;
  ExpenseSettlement settlement = ExpenseSettlement.trust;
  DateTime? documentOn;
  DateTime? paidOn;
  DateTime? serviceFrom;
  DateTime? serviceTo;
  bool recoverable = false;
  ExpenseDocument? document;
  String payee = '';
  String reference = '';
  String total = '';
  String tax = '';
  String recoverableAmount = '';

  bool get isStatement => kind == ExpenseKind.coOwnershipStatement;

  ExpenseSettlement get effectiveSettlement =>
      isStatement ? ExpenseSettlement.none : settlement;

  ExpenseDraft copy() => ExpenseDraft()
    ..kind = kind
    ..propertyId = propertyId
    ..unitId = unitId
    ..categoryId = categoryId
    ..rubric = rubric
    ..settlement = settlement
    ..documentOn = documentOn
    ..paidOn = paidOn
    ..serviceFrom = serviceFrom
    ..serviceTo = serviceTo
    ..recoverable = recoverable
    ..document = document
    ..payee = payee
    ..reference = reference
    ..total = total
    ..tax = tax
    ..recoverableAmount = recoverableAmount;

  int? _minor(String text, String currency) =>
      AmountParser.parse(text, currency: currency);

  int recoverableMinor(String currency) =>
      recoverable ? _minor(recoverableAmount, currency) ?? 0 : 0;

  bool needsDocument(String currency) =>
      recoverableMinor(currency) > 0 || effectiveSettlement.needsDocument;

  /// Champs obligatoires encore vides, au sens du compteur « champs requis ».
  int missingRequired() => [
    propertyId == null,
    categoryId == null,
    payee.trim().isEmpty,
    documentOn == null,
    serviceFrom == null,
    serviceTo == null,
    total.trim().isEmpty,
    if (isStatement) unitId == null,
  ].where((missing) => missing).length;

  ExpenseDraftErrors validate(String currency, DateTime today) {
    final day = DateTime(today.year, today.month, today.day);
    final amount = _minor(total, currency);
    final taxMinor = tax.trim().isEmpty ? 0 : _minor(tax, currency);
    final recoverableValue = recoverable
        ? _minor(recoverableAmount, currency)
        : 0;
    final doc = documentOn;
    final paid = paidOn;
    final from = serviceFrom;
    final to = serviceTo;
    return ExpenseDraftErrors(
      property: propertyId == null ? 'Choisissez le bien.' : null,
      unit: isStatement && unitId == null
          ? 'Choisissez le lot du relevé.'
          : null,
      category: categoryId == null ? 'Choisissez le type de dépense.' : null,
      payee: payee.trim().isEmpty ? 'Indiquez le bénéficiaire.' : null,
      documentOn: doc == null
          ? 'Indiquez la date de la pièce.'
          : doc.isAfter(day)
          ? dateMessage
          : null,
      paidOn:
          paid != null &&
              (paid.isAfter(day) || (doc != null && paid.isBefore(doc)))
          ? 'La date de paiement doit suivre la date de la pièce.'
          : null,
      period: from == null || to == null
          ? 'Indiquez le début et la fin du service.'
          : to.isBefore(from)
          ? 'La fin du service doit suivre son début.'
          : null,
      total: amount == null || amount <= 0
          ? 'Le montant doit être supérieur à 0.'
          : null,
      tax: taxMinor == null
          ? 'La TVA n’est pas un montant valide.'
          : amount != null && taxMinor > amount
          ? 'La TVA ne peut pas dépasser le montant TTC.'
          : null,
      recoverable: !recoverable
          ? null
          : recoverableValue == null || recoverableValue <= 0
          ? 'Indiquez la part récupérable.'
          : amount != null && recoverableValue > amount
          ? 'La part récupérable ne peut pas dépasser le montant.'
          : null,
      rubric: recoverable && rubric == null
          ? 'Choisissez la rubrique récupérable de la liste.'
          : null,
      document: needsDocument(currency) && document == null
          ? 'Une pièce justificative est obligatoire.'
          : null,
    );
  }

  ExpenseInput? toInput(String currency) {
    final amount = _minor(total, currency);
    final category = categoryId;
    final property = propertyId;
    final doc = documentOn;
    final from = serviceFrom;
    final to = serviceTo;
    if (amount == null ||
        category == null ||
        property == null ||
        doc == null ||
        from == null ||
        to == null) {
      return null;
    }
    final recoverableUnits = recoverableMinor(currency);
    return ExpenseInput(
      propertyId: property,
      unitId: isStatement ? unitId : null,
      kind: kind,
      categoryTermId: category,
      payeeLabel: payee.trim(),
      reference: reference.trim(),
      documentOn: doc,
      serviceFrom: from,
      serviceToInclusive: to,
      totalGross: amount,
      taxAmount: tax.trim().isEmpty ? 0 : _minor(tax, currency) ?? 0,
      recoverableAmount: recoverableUnits,
      recoverableRubric: recoverableUnits > 0 ? rubric : null,
      settlement: effectiveSettlement,
      paidOn: paidOn,
      document: document,
    );
  }
}
