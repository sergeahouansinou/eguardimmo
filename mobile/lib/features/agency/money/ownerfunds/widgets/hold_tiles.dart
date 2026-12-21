import 'package:flutter/material.dart';

import '../../../../../core/display/list_display_options.dart';
import '../../../../../core/widgets/compact_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/fee_statement.dart';
import '../models/owner_funds_enums.dart';
import '../models/payout_hold.dart';
import '../models/payout_request.dart';
import '../models/rows.dart';
import '../models/support.dart';
import '../models/trust.dart';
import 'owner_funds_parts.dart';

String holdAmountText(PayoutHold hold) =>
    hold.kind == HoldKind.full ? 'Totalité' : hold.amount?.text ?? '—';

class const HoldTile({
  super.key,
  required final HoldRow row,
  required final DisplayMode mode,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final hold = row.hold;
    final status = StatusPill(
      label: hold.isActive ? hold.reason.label : 'Levée',
      tone: hold.isActive ? PillTone.warning : PillTone.neutral,
    );
    if (mode == DisplayMode.compact) {
      return CompactRow(
        title: row.name,
        subtitle: hold.reason.label,
        trailing: holdAmountText(hold),
        onTap: onOpen,
      );
    }
    return RegisterRow(
      title: row.name,
      amount: holdAmountText(hold),
      subtitle: hold.kind.label,
      status: status,
      note: hold.createdAt == null
          ? null
          : 'Posée le ${dayText(hold.createdAt)}',
      onTap: onOpen,
    );
  }
}

class const FeeTile({
  super.key,
  required final FeeRow row,
  required final DisplayMode mode,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final fee = row.fee;
    final rate = fee.rateText ?? fee.kind.label;
    if (mode == DisplayMode.compact) {
      return CompactRow(
        title: row.name,
        subtitle: monthLabelOf(fee),
        trailing: fee.total.text,
        onTap: onOpen,
      );
    }
    return RegisterRow(
      title: row.name,
      amount: fee.total.text,
      subtitle: '${monthLabelOf(fee)} · $rate',
      note: fee.minimumApplied ? 'Minimum de perception appliqué' : null,
      onTap: onOpen,
    );
  }
}

String monthLabelOf(FeeStatement fee) => monthLabel(fee.month);

class const DepositTile({
  super.key,
  required final TrustDeposit deposit,
  required final DisplayMode mode,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (mode == DisplayMode.compact) {
      return CompactRow(
        title: deposit.bankReference,
        subtitle: dayText(deposit.executedOn),
        trailing: deposit.amount.text,
        onTap: onOpen,
      );
    }
    return RegisterRow(
      title: deposit.bankReference,
      amount: deposit.amount.text,
      subtitle: 'Opération du ${dayText(deposit.executedOn)}',
      status: StatusPill(
        label: deposit.status.label,
        tone: deposit.status.tone,
      ),
      note: deposit.secondApproverRequired ? 'Second validateur requis' : null,
      onTap: onOpen,
    );
  }
}

class const RequestTile({
  super.key,
  required final RequestRow row,
  required final DisplayMode mode,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final PayoutAccountRequest request = row.request;
    final account = last4Text(request.bankLast4);
    if (mode == DisplayMode.compact) {
      return CompactRow(
        title: row.name,
        subtitle: account,
        trailing: request.status.label,
        onTap: onOpen,
      );
    }
    return RegisterRow(
      title: row.name,
      subtitle: '$account · ${request.holderName ?? 'Titulaire non précisé'}',
      status: StatusPill(
        label: request.status.label,
        tone: request.status.tone,
      ),
      note: request.createdAt == null
          ? null
          : 'Demandé le ${dayText(request.createdAt)}',
      onTap: onOpen,
    );
  }
}
