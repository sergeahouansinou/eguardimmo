import 'package:flutter/material.dart';

import '../models/rent_enums.dart';
import '../models/rent_rows.dart';
import 'reg/reg_sheets.dart';
import 'reg/reg_style.dart';
import 'rent_text.dart';

class const InstallmentMenuHandlers({
  required final VoidCallback onDetail,
  required final VoidCallback onRecord,
  required final VoidCallback onRemind,
  required final VoidCallback onPayments,
  required final VoidCallback onDownloadReceipt,
  required final VoidCallback onDownloadNotice,
  required final VoidCallback onIssueNotice,
  required final VoidCallback onCancel,
}) {}

Future<void> showInstallmentMenu(
  BuildContext context, {
  required InstallmentRow row,
  required bool canRecord,
  required bool canOperate,
  required InstallmentMenuHandlers handlers,
}) {
  final item = row.installment;
  final name =
      '${RentText.period(item.periodStart, item.periodEnd)} · ${row.tenant}';
  final paid = item.status == InstallmentStatus.paid;
  final cancellable =
      canOperate &&
      (item.status == InstallmentStatus.upcoming ||
          item.status == InstallmentStatus.issued);
  return showMenuSheet(
    context,
    title: name,
    actions: [
      MenuAction(
        icon: RentIcons.eye,
        label: 'Voir le détail',
        onTap: handlers.onDetail,
      ),
      if (item.status.isOpen && canRecord)
        MenuAction(
          icon: RentIcons.addPayment,
          label: 'Enregistrer un paiement',
          onTap: handlers.onRecord,
        ),
      if (item.isOverdue && item.partyId != null)
        MenuAction(
          icon: RentIcons.remind,
          label: 'Relancer le locataire',
          onTap: handlers.onRemind,
        ),
      MenuAction(
        icon: RentIcons.payments,
        label: 'Voir les paiements',
        onTap: handlers.onPayments,
      ),
      if (paid && item.receipt != null)
        MenuAction(
          icon: RentIcons.download,
          label: 'Télécharger la quittance',
          onTap: handlers.onDownloadReceipt,
        ),
      if (item.status == InstallmentStatus.upcoming &&
          item.canIssueNotice &&
          canOperate)
        MenuAction(
          icon: RentIcons.issue,
          label: 'Émettre l’avis d’échéance',
          onTap: handlers.onIssueNotice,
        ),
      if (item.status.isOpen && item.notice != null)
        MenuAction(
          icon: RentIcons.download,
          label: 'Télécharger l’avis',
          onTap: handlers.onDownloadNotice,
        ),
      if (cancellable)
        MenuAction(
          icon: RentIcons.stop,
          label: 'Annuler l’échéance',
          danger: true,
          onTap: handlers.onCancel,
        ),
    ],
  );
}
