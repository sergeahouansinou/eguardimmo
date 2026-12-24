import 'package:flutter/material.dart';

import '../../../org_ui/ag_overlays.dart';
import '../models/bank_account.dart';

enum BankMenuAction() {
  addAccount,
  statements,
  reconciliations,
  rules,
  acceptSuggestions,
  account,
}

class const BankMenuChoice({
  required final BankMenuAction action,
  final String? accountId,
}) {}

/// Feuille « Banque » : accès aux écrans qui ne figurent pas sur la planche
/// (comptes, relevés, rapprochements, règles, suggestions sûres).
Future<BankMenuChoice?> showBankMoreSheet(
  BuildContext context, {
  required bool canWrite,
  required List<BankAccount> accounts,
  required int safeSuggestions,
}) => showAgSheet<BankMenuChoice>(
  context,
  builder: (context) {
    void pick(BankMenuAction action, {String? accountId}) =>
        Navigator.of(context)
            .pop(BankMenuChoice(action: action, accountId: accountId));
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AgSheetTitle(title: 'Banque'),
          if (canWrite && safeSuggestions > 0)
            AgSheetOption(
              label:
                  'Accepter ${safeSuggestions > 50 ? 50 : safeSuggestions} '
                  'suggestion${safeSuggestions > 1 ? 's' : ''} '
                  'sûre${safeSuggestions > 1 ? 's' : ''}',
              icon: const IconData(0xf3fe, fontFamily: 'AuthIcons'),
              onTap: () => pick(BankMenuAction.acceptSuggestions),
            ),
          AgSheetOption(
            label: 'Rapprochements mensuels',
            icon: const IconData(0xf660, fontFamily: 'AuthIcons'),
            onTap: () => pick(BankMenuAction.reconciliations),
          ),
          AgSheetOption(
            label: 'Relevés importés',
            icon: const IconData(0xf639, fontFamily: 'AuthIcons'),
            onTap: () => pick(BankMenuAction.statements),
          ),
          AgSheetOption(
            label: 'Règles de rapprochement',
            icon: const IconData(0xf8ed, fontFamily: 'AuthIcons'),
            onTap: () => pick(BankMenuAction.rules),
          ),
          for (final account in accounts)
            AgSheetOption(
              label: 'Fiche de ${account.label}',
              icon: const IconData(0xf617, fontFamily: 'AuthIcons'),
              onTap: () => pick(BankMenuAction.account, accountId: account.id),
            ),
          if (canWrite)
            AgSheetOption(
              label: 'Ajouter un compte',
              icon: const IconData(0xf489, fontFamily: 'AuthIcons'),
              onTap: () => pick(BankMenuAction.addAccount),
            ),
          AgSheetOption(
            label: 'Fermer',
            icon: const IconData(0xf404, fontFamily: 'AuthIcons'),
            onTap: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  },
);
