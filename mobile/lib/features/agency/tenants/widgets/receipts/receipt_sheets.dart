import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../kit/kit_buttons.dart';
import '../../../kit/kit_overlays.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../../../recovery/models/debtor_account.dart';
import '../../models/tenant_receipts.dart';
import '../tenant_icons.dart';

enum ReceiptAction() {
  view,
  addPayment,
  settle,
  payments,
  reminders,
}

Future<ReceiptAction?> showReceiptActions(
  BuildContext context,
  TenantReceipt receipt,
) => showKitSheet<ReceiptAction>(
  context,
  builder: (sheet) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      KitSheetTitle(receipt.number),
      if (receipt.state != ReceiptState.cancelled)
        KitSheetOption(
          label: receipt.state == ReceiptState.paid
              ? 'Voir la quittance'
              : 'Voir l’appel de loyer',
          icon: TenantIcons.view,
          onTap: () => Navigator.of(sheet).pop(ReceiptAction.view),
        ),
      if (receipt.state == ReceiptState.unpaid) ...[
        KitSheetOption(
          label: 'Ajouter un paiement',
          icon: TenantIcons.collect,
          onTap: () => Navigator.of(sheet).pop(ReceiptAction.addPayment),
        ),
        KitSheetOption(
          label: 'Marquer comme soldé',
          icon: KitIcons.toastCheck,
          onTap: () => Navigator.of(sheet).pop(ReceiptAction.settle),
        ),
      ],
      KitSheetOption(
        label: 'Historique des paiements',
        icon: TenantIcons.history,
        onTap: () => Navigator.of(sheet).pop(ReceiptAction.payments),
      ),
      KitSheetOption(
        label: 'Historique des relances',
        icon: KitIcons.bell,
        onTap: () => Navigator.of(sheet).pop(ReceiptAction.reminders),
      ),
      KitSheetOption(
        label: 'Fermer',
        icon: KitIcons.close,
        color: KitColors.text2,
        onTap: () => Navigator.of(sheet).pop(),
      ),
    ],
  ),
);

enum ReminderChoice() {
  remind,
  openCase,
}

Future<ReminderChoice?> showReceiptReminders(
  BuildContext context, {
  required TenantReceipt receipt,
  required List<DebtTimelineEntry> reminders,
  required bool canRemind,
  required bool busy,
}) => showKitSheet<ReminderChoice>(
  context,
  builder: (sheet) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Row(
          spacing: 10,
          children: [
            const Icon(KitIcons.bell, size: 22, color: KitColors.okDark),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Historique des relances',
                    style: TextStyle(
                      fontSize: 15,
                      height: 20 / 15,
                      fontWeight: FontWeight.w600,
                      color: KitColors.text,
                    ),
                  ),
                  Text(receipt.number, style: KitText.tiny),
                ],
              ),
            ),
            KitIconButton(
              icon: TenantIcons.close,
              tooltip: 'Fermer',
              color: KitColors.text2,
              size: 20,
              onPressed: () => Navigator.of(sheet).pop(),
            ),
          ],
        ),
        if (reminders.isEmpty)
          const KitEmpty(
            title: 'Aucune relance envoyée',
            icon: TenantIcons.noReminder,
          )
        else
          for (var i = 0; i < reminders.length; i++)
            _ReminderRow(index: i + 1, entry: reminders[i]),
        if (canRemind && receipt.state == ReceiptState.unpaid) ...[
          KitButton(
            label: 'Relancer le locataire',
            expanded: true,
            busy: busy,
            onPressed: () => Navigator.of(sheet).pop(ReminderChoice.remind),
          ),
          Center(
            child: KitTextButton(
              label: 'Ouvrir un dossier de recouvrement',
              onPressed: () => Navigator.of(sheet).pop(ReminderChoice.openCase),
            ),
          ),
        ],
      ],
    ),
  ),
);

class const _ReminderRow({
  required final int index,
  required final DebtTimelineEntry entry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 8),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: KitColors.line)),
    ),
    child: Row(
      spacing: 10,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: KitColors.accentTint,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$index',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: KitColors.accentDark,
            ),
          ),
        ),
        const Expanded(
          child: Text(
            'Relance',
            style: TextStyle(
              fontSize: 13,
              height: 18 / 13,
              fontWeight: FontWeight.w600,
              color: KitColors.text,
            ),
          ),
        ),
        Text(
          Formatters.dateLong(entry.date),
          style: KitText.sub.copyWith(color: KitColors.text2),
        ),
      ],
    ),
  );
}
