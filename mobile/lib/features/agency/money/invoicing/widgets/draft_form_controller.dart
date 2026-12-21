import 'package:flutter/material.dart';

import '../../../../../core/models/money.dart';
import '../../models/amount_parser.dart';
import '../../widgets/amount_field.dart';
import '../models/catalog_models.dart';
import '../models/draft_input.dart';
import '../models/quantity.dart';
import '../viewmodels/invoice_form_viewmodel.dart';

/// Saisie d'une ligne : textes dans des contrôleurs, nature et TVA choisies
/// dans les référentiels du serveur.
class DraftLineEditor({
  var String? itemTermId,
  var TaxRateOption? taxRate,
  String initialDescription = '',
  String initialQuantity = '1',
  String initialPrice = '',
}) {
  this
    : description = TextEditingController(text: initialDescription),
      quantity = TextEditingController(text: initialQuantity),
      price = TextEditingController(text: initialPrice);

  final TextEditingController description;
  final TextEditingController quantity;
  final TextEditingController price;

  late final Listenable changes = Listenable.merge([
    description,
    quantity,
    price,
  ]);

  void dispose() {
    description.dispose();
    quantity.dispose();
    price.dispose();
  }
}

/// État du formulaire de brouillon. Les erreurs portent les clés du serveur
/// (`recipient_party_id`, `lines.0.unit_price`…) : celles de la validation
/// locale et celles d'un refus 422 s'affichent au même endroit.
class DraftFormController(final InvoiceFormContext context)
    extends ChangeNotifier {
  late String? recipientId = context.draft?.recipientPartyId;
  late String? recipientName = context.recipient?.name;
  late DateTime? dueOn = context.draft?.dueOn;
  late DateTime? serviceFrom = context.draft?.serviceFrom;
  late DateTime? serviceTo = context.draft?.serviceTo;
  late final List<DraftLineEditor> lines = _initialLines()..forEach(_track);
  Map<String, String> _errors = const {};

  String? errorFor(String key) => _errors[key];

  List<DraftLineEditor> _initialLines() {
    final draft = context.draft;
    if (draft == null || draft.lines.isEmpty) {
      return [DraftLineEditor(taxRate: _defaultRate())];
    }
    return [
      for (final line in draft.lines)
        DraftLineEditor(
          itemTermId: line.itemTermId,
          taxRate: _rateOf(line.taxCategory.key, line.taxRatePcm),
          initialDescription: line.description,
          initialQuantity: Milli.formatQuantity(line.quantityMilli),
          initialPrice: AmountParser.format(
            line.unitPrice,
            currency: context.currency,
          ),
        ),
    ];
  }

  TaxRateOption? _defaultRate() {
    final standard =
        context.taxRates.where((rate) => rate.category.key == 'S').toList()
          ..sort((a, b) => b.ratePcm.compareTo(a.ratePcm));
    return standard.firstOrNull ?? context.taxRates.firstOrNull;
  }

  TaxRateOption? _rateOf(String category, int ratePcm) {
    for (final rate in context.taxRates) {
      if (rate.category.key == category && rate.ratePcm == ratePcm) return rate;
    }
    return null;
  }

  String? termLabel(String? id) {
    if (id == null) return null;
    for (final term in context.itemTerms) {
      if (term.id == id) return term.label;
    }
    return 'Nature conservée du brouillon';
  }

  void setRecipient(String id, String name) {
    recipientId = id;
    recipientName = name;
    _clear('recipient_party_id');
  }

  void setDates({
    DateTime? due,
    DateTime? from,
    DateTime? to,
    bool clearDue = false,
    bool clearFrom = false,
    bool clearTo = false,
  }) {
    if (due != null || clearDue) dueOn = due;
    if (from != null || clearFrom) serviceFrom = from;
    if (to != null || clearTo) serviceTo = to;
    _errors = const {};
    notifyListeners();
  }

  void touch() => notifyListeners();

  void _track(DraftLineEditor line) =>
      line.changes.addListener(notifyListeners);

  void addLine() {
    final line = DraftLineEditor(taxRate: _defaultRate());
    _track(line);
    lines.add(line);
    notifyListeners();
  }

  void removeLine(int index) {
    if (lines.length <= 1) return;
    final line = lines.removeAt(index);
    line.changes.removeListener(notifyListeners);
    line.dispose();
    _errors = const {};
    notifyListeners();
  }

  /// Aperçu HT de la ligne, en entiers ; null tant que la saisie est
  /// incomplète. Le serveur recalcule et fait foi (TVA comprise).
  Money? previewNet(DraftLineEditor line) {
    final quantity = Milli.parseQuantity(line.quantity.text);
    final price = AmountField.read(line.price, context.currency);
    if (quantity == null || price == null) return null;
    return Money(Milli.lineNet(price, quantity), context.currency);
  }

  Money previewTotal() => Money(
    lines.fold(0, (sum, line) => sum + (previewNet(line)?.minor ?? 0)),
    context.currency,
  );

  void showServerErrors(Map<String, List<String>> errors) {
    _errors = {
      for (final MapEntry(:key, :value) in errors.entries)
        if (value.isNotEmpty) key: value.first,
    };
    notifyListeners();
  }

  /// Valide la saisie ; renvoie la demande à envoyer, ou null et les erreurs.
  DraftInput? build() {
    final errors = <String, String>{};
    final recipient = recipientId;
    if (recipient == null) {
      errors['recipient_party_id'] = 'Choisissez le destinataire';
    }
    if (serviceFrom != null &&
        serviceTo != null &&
        serviceTo!.isBefore(serviceFrom!)) {
      errors['service_to'] = 'La fin de prestation précède son début';
    }
    final inputs = <DraftLineInput>[];
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final description = line.description.text.trim();
      final quantity = Milli.parseQuantity(line.quantity.text);
      final price = AmountField.read(line.price, context.currency);
      final rate = line.taxRate;
      if (line.itemTermId == null) {
        errors['lines.$i.item_term_id'] = 'Choisissez la nature de la ligne';
      }
      if (description.isEmpty) {
        errors['lines.$i.description'] = 'Désignation obligatoire';
      }
      if (quantity == null) {
        errors['lines.$i.quantity_milli'] =
            'Quantité invalide (jusqu’à 3 décimales)';
      }
      if (price == null || price <= 0) {
        errors['lines.$i.unit_price'] = line.price.text.trim().isEmpty
            ? 'Prix unitaire obligatoire'
            : 'Prix unitaire invalide';
      }
      if (rate == null) errors['lines.$i.tax_rate_key'] = 'Choisissez la TVA';
      if (recipient != null &&
          line.itemTermId != null &&
          description.isNotEmpty &&
          quantity != null &&
          price != null &&
          price > 0 &&
          rate != null) {
        inputs.add(
          DraftLineInput(
            itemTermId: line.itemTermId!,
            description: description,
            quantityMilli: quantity,
            unitPrice: price,
            taxCategory: rate.category,
            taxRateKey: rate.key,
          ),
        );
      }
    }
    _errors = errors;
    notifyListeners();
    final draft = context.draft;
    return errors.isEmpty && recipient != null
        ? DraftInput(
            recipientPartyId: recipient,
            lines: inputs,
            dueOn: dueOn,
            serviceFrom: serviceFrom,
            serviceTo: serviceTo,
            leaseId: draft?.leaseId,
            mandateId: draft?.mandateId,
          )
        : null;
  }

  void _clear(String key) {
    _errors = {..._errors}..remove(key);
    notifyListeners();
  }

  @override
  void dispose() {
    for (final line in lines) {
      line.changes.removeListener(notifyListeners);
      line.dispose();
    }
    super.dispose();
  }
}
