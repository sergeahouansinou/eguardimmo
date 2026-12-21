import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../models/mandate_commands.dart';
import '../models/mandate_enums.dart';
import '../models/mandate_format.dart';
import '../models/mandate_term_defaults.dart';
import '../models/mandate_terms.dart';
import 'form_fields.dart';

const _maxMinor = 100000000000;

/// État du formulaire d'honoraires partagé par la création de mandat, les
/// honoraires par défaut et l'avenant. Les erreurs du client et celles du
/// serveur (`terms.fee_basis_points`, `fee_basis_points`) s'affichent sous le
/// champ concerné.
class TermsFormController({
  required final String currency,
  var FeeKind kind = FeeKind.percentage,
  var FeeBase base = FeeBase.rent,
  var FeeTaxMode tax = FeeTaxMode.exclTax,
  int? rateBps,
  int? flatMinor,
  int payoutDayInit = 5,
  int minimumMinor = 0,
  int worksLimitMinor = 0,
  int? lettingBps,
  int? worksBps,
}) extends ChangeNotifier {
  final basisPoints = TextEditingController(
    text: rateBps == null ? '' : BasisPoints.input(rateBps),
  );
  final flat = TextEditingController(
    text: flatMinor == null ? '' : MinorUnits.input(flatMinor, currency),
  );
  final payoutDay = TextEditingController(text: '$payoutDayInit');
  final minimum = TextEditingController(
    text: MinorUnits.input(minimumMinor, currency),
  );
  final worksLimit = TextEditingController(
    text: MinorUnits.input(worksLimitMinor, currency),
  );
  final lettingBasisPoints = TextEditingController(
    text: lettingBps == null ? '' : BasisPoints.input(lettingBps),
  );
  final worksBasisPoints = TextEditingController(
    text: worksBps == null ? '' : BasisPoints.input(worksBps),
  );
  Map<String, String> errors = {};

  factory TermsFormController.fromDefaults(MandateTermDefaults defaults) =>
      TermsFormController(
        currency: defaults.currency,
        kind: defaults.feeKind,
        base: defaults.feeBase,
        tax: defaults.taxMode,
        rateBps: defaults.feeBasisPoints,
        flatMinor: defaults.feeFlatAmount?.minor,
        payoutDayInit: defaults.payoutDay,
        minimumMinor: defaults.feeMinimum.minor,
        worksLimitMinor: defaults.worksLimit.minor,
        lettingBps: defaults.lettingFeeBasisPoints,
        worksBps: defaults.worksFeeBasisPoints,
      );

  factory TermsFormController.fromTerms(MandateTerms terms, String currency) =>
      TermsFormController(
        currency: currency,
        kind: terms.feeKind,
        base: terms.feeBase ?? FeeBase.rent,
        tax: terms.taxMode,
        rateBps: terms.feeBasisPoints,
        flatMinor: terms.feeFlatAmount?.minor,
        payoutDayInit: terms.payoutDay,
        minimumMinor: terms.feeMinimum.minor,
        worksLimitMinor: terms.worksLimit.minor,
        lettingBps: terms.lettingFeeBasisPoints,
        worksBps: terms.worksFeeBasisPoints,
      );

  void setKind(FeeKind value) {
    kind = value;
    notifyListeners();
  }

  void setBase(FeeBase value) {
    base = value;
    notifyListeners();
  }

  void setTax(FeeTaxMode value) {
    tax = value;
    notifyListeners();
  }

  void showServerErrors(Map<String, List<String>> fieldErrors) {
    final next = <String, String>{};
    for (final entry in fieldErrors.entries) {
      final key = entry.key.replaceFirst('terms.', '');
      if (entry.value.isNotEmpty) next[key] = entry.value.first;
    }
    errors = next;
    notifyListeners();
  }

  /// Valide la saisie ; renvoie null (erreurs affichées) si elle est incorrecte.
  TermsInput? validate() {
    final next = <String, String>{};
    int? bps;
    int? flatMinor;
    if (kind == FeeKind.percentage) {
      bps = BasisPoints.parse(basisPoints.text);
      if (bps == null) {
        next['fee_basis_points'] = 'Indiquez un taux entre 0 et 100 %.';
      }
    } else {
      flatMinor = _amount(flat.text, 'fee_flat_amount', next);
    }
    final day = int.tryParse(payoutDay.text.trim());
    if (day == null || day < 1 || day > 28) {
      next['payout_day'] = 'Indiquez un jour de reversement entre 1 et 28.';
    }
    final minimumMinor = _amount(minimum.text, 'fee_minimum_amount', next);
    final worksMinor = _amount(worksLimit.text, 'works_limit_amount', next);
    final letting = _optionalRate(
      lettingBasisPoints.text,
      'letting_fee_basis_points',
      next,
    );
    final works = _optionalRate(
      worksBasisPoints.text,
      'works_fee_basis_points',
      next,
    );
    errors = next;
    notifyListeners();
    if (next.isNotEmpty) return null;
    return TermsInput(
      feeKind: kind,
      feeBasisPoints: bps,
      feeFlatMinor: flatMinor,
      payoutDay: day!,
      worksLimitMinor: worksMinor!,
      feeBase: base,
      feeMinimumMinor: minimumMinor!,
      taxMode: tax,
      lettingFeeBasisPoints: letting,
      worksFeeBasisPoints: works,
    );
  }

  int? _amount(String text, String key, Map<String, String> into) {
    final minor = MinorUnits.parse(text, currency);
    if (minor == null || minor > _maxMinor) {
      into[key] = 'Montant invalide.';
      return null;
    }
    return minor;
  }

  int? _optionalRate(String text, String key, Map<String, String> into) {
    if (text.trim().isEmpty) return null;
    final value = BasisPoints.parse(text);
    if (value == null) into[key] = 'Taux invalide (0 à 100 %).';
    return value;
  }

  @override
  void dispose() {
    for (final controller in [
      basisPoints,
      flat,
      payoutDay,
      minimum,
      worksLimit,
      lettingBasisPoints,
      worksBasisPoints,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }
}

class const TermsFormFields({
  super.key,
  required final TermsFormController controller,
  final bool withRates = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final errors = controller.errors;
        final unit = controller.currency;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            ChoiceField<FeeKind>(
              label: 'Honoraires de gestion',
              values: FeeKind.values,
              selected: controller.kind,
              labelOf: (kind) => kind.label,
              onChanged: controller.setKind,
              error: errors['fee_kind'],
            ),
            if (controller.kind == FeeKind.percentage)
              ErrorTextField(
                label: 'Taux (%)',
                placeholder: 'Ex. : 7',
                controller: controller.basisPoints,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                error: errors['fee_basis_points'],
              )
            else
              ErrorTextField(
                label: 'Forfait mensuel ($unit)',
                placeholder: 'Ex. : 50',
                controller: controller.flat,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                error: errors['fee_flat_amount'],
              ),
            ChoiceField<FeeBase>(
              label: 'Base de calcul',
              values: FeeBase.values,
              selected: controller.base,
              labelOf: (base) => base.label,
              onChanged: controller.setBase,
              error: errors['fee_base'],
            ),
            ChoiceField<FeeTaxMode>(
              label: 'Taxes',
              values: FeeTaxMode.values,
              selected: controller.tax,
              labelOf: (tax) => tax.label,
              onChanged: controller.setTax,
              error: errors['fee_tax_mode'],
            ),
            ErrorTextField(
              label: 'Honoraires minimum ($unit)',
              placeholder: '0',
              controller: controller.minimum,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              error: errors['fee_minimum_amount'],
            ),
            ErrorTextField(
              label: 'Jour de reversement (1 à 28)',
              placeholder: 'Ex. : 5',
              controller: controller.payoutDay,
              keyboardType: TextInputType.number,
              error: errors['payout_day'],
            ),
            ErrorTextField(
              label: 'Plafond de travaux sans accord ($unit)',
              placeholder: '0',
              controller: controller.worksLimit,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              error: errors['works_limit_amount'],
            ),
            if (withRates) ...[
              ErrorTextField(
                label: 'Honoraires de mise en location (%, facultatif)',
                placeholder: 'Ex. : 50',
                controller: controller.lettingBasisPoints,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                error: errors['letting_fee_basis_points'],
              ),
              ErrorTextField(
                label: 'Honoraires sur travaux (%, facultatif)',
                placeholder: 'Ex. : 5',
                controller: controller.worksBasisPoints,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                error: errors['works_fee_basis_points'],
              ),
            ],
          ],
        );
      },
    );
  }
}
