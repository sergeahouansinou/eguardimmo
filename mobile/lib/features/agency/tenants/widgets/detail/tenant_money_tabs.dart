import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../../models/tenant_receipts.dart';
import '../../models/tenant_rent.dart';
import '../tenant_atoms.dart';
import '../tenant_icons.dart';

TenantPillTone toneOfReceipt(ReceiptState state) => switch (state) {
  ReceiptState.unpaid => TenantPillTone.danger,
  ReceiptState.paid => TenantPillTone.ok,
  ReceiptState.cancelled => TenantPillTone.neutral,
};

class const TenantReceiptsList({
  super.key,
  required final List<TenantReceipt> receipts,
  required final void Function(TenantReceipt receipt) onOpen,
  final void Function(TenantReceipt receipt)? onActions,
  final String emptyTitle = 'Aucune quittance',
  final String emptyMessage =
      'Les quittances apparaissent dès la première échéance émise.',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (receipts.isEmpty) {
      return KitEmpty(
        title: emptyTitle,
        message: emptyMessage,
        icon: TenantIcons.lease,
      );
    }
    return KitRegister(
      children: [
        for (var i = 0; i < receipts.length; i++)
          _ReceiptRow(
            receipt: receipts[i],
            last: i == receipts.length - 1,
            onOpen: () => onOpen(receipts[i]),
            onActions: onActions == null ? null : () => onActions!(receipts[i]),
          ),
      ],
    );
  }
}

class const _ReceiptRow({
  required final TenantReceipt receipt,
  required final bool last,
  required final VoidCallback onOpen,
  required final VoidCallback? onActions,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = receipt.state;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: KitColors.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label:
                  '${receipt.number}, ${receipt.label}, ${receipt.amount.text}, ${state.label}',
              excludeSemantics: true,
              child: InkWell(
                onTap: onOpen,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    12,
                    8,
                    onActions == null ? 12 : 4,
                    8,
                  ),
                  child: Row(
                    spacing: 6,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              receipt.number,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _strong,
                            ),
                            Text(
                              receipt.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: KitText.tiny,
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        spacing: 3,
                        children: [
                          Text(receipt.amount.text, style: _strong),
                          TenantPill(
                            label: state.label,
                            tone: toneOfReceipt(state),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (onActions != null)
            Semantics(
              button: true,
              label: 'Actions pour ${receipt.number}',
              excludeSemantics: true,
              child: InkWell(
                onTap: onActions,
                child: const SizedBox.square(
                  dimension: 40,
                  child: Icon(
                    TenantIcons.more,
                    size: 20,
                    color: KitColors.muted,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

const _strong = TextStyle(
  fontSize: 13,
  height: 18 / 13,
  fontWeight: FontWeight.w600,
  color: KitColors.text,
);

class const TenantPaymentsList({
  super.key,
  required final List<TenantPayment> payments,
  required final void Function(TenantPayment payment) onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (payments.isEmpty) {
      return const KitEmpty(
        title: 'Aucun paiement',
        message: 'Les paiements enregistrés apparaîtront ici.',
        icon: TenantIcons.collect,
      );
    }
    return KitRegister(
      children: [
        for (var i = 0; i < payments.length; i++)
          DecoratedBox(
            decoration: BoxDecoration(
              border: i == payments.length - 1
                  ? null
                  : const Border(bottom: BorderSide(color: KitColors.line)),
            ),
            child: Semantics(
              button: true,
              label:
                  '${Formatters.dateLong(payments[i].receivedOn)}, ${payments[i].method.label}, ${payments[i].amount.text}${payments[i].cancelled ? ', annulé' : ''}',
              excludeSemantics: true,
              child: InkWell(
                onTap: () => onOpen(payments[i]),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    spacing: 10,
                    children: [
                      const Icon(
                        TenantIcons.collect,
                        size: 20,
                        color: KitColors.okDark,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              Formatters.dateLong(payments[i].receivedOn),
                              style: _strong,
                            ),
                            Text(
                              payments[i].cancelled
                                  ? '${payments[i].method.label} · Annulé'
                                  : payments[i].method.label,
                              style: KitText.tiny,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        payments[i].amount.text,
                        style: _strong.copyWith(
                          fontSize: 14,
                          decoration: payments[i].cancelled
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
