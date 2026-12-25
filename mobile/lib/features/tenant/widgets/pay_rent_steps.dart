import 'package:flutter/material.dart';

import '../../../core/models/money.dart';
import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../spaces/formatting/sp_dates.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/online_payment.dart';
import '../viewmodels/pay_rent_viewmodel.dart';

Color get _control =>
    EgBrightness.pick(const Color(0xFFB7C4C7), EgTokens.darkBorderToggle);

/// Trois barres de 4 px : l'étape en cours et les précédentes sont pleines.
class const PayStepBars({super.key, required final PayStep step})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Étape ${step.index + 1} sur 3',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
        child: Row(
          spacing: 4,
          children: [
            for (var i = 0; i < 3; i++)
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: i <= step.index
                        ? HomeColors.accentFill
                        : EgBrightness.pick(
                            const Color(0xFFD9E1E3),
                            EgTokens.darkBorderDefault,
                          ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class const PayInstallmentRow({
  super.key,
  required final PayableInstallment installment,
  required final bool selected,
  required final bool late,
  required final VoidCallback onToggle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final month = SpDates.monthYear(installment.dueDate);
    return Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: false,
      label: 'Échéance du ${SpDates.full(installment.dueDate)}',
      child: InkWell(
        onTap: onToggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              spacing: 12,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? HomeColors.accentFill : null,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: selected ? HomeColors.accent : _control,
                      width: 1.5,
                    ),
                  ),
                  child: selected
                      ? const Icon(SpIcons.check, size: 14, color: Colors.white)
                      : null,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(month, style: SpText.strong),
                      Text(
                        'Échéance du ${SpDates.dayMonth(installment.dueDate)}${late ? ' · en retard' : ''}',
                        style: SpText.tiny,
                      ),
                    ],
                  ),
                ),
                Text(installment.remaining.text, style: SpText.strong),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const PayMethodRow({
  super.key,
  required final OnlineMethod method,
  required final bool selected,
  required final VoidCallback onPick,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final detail = switch (method) {
      OnlineMethod.card => 'Réglez sur la page sécurisée du prestataire',
      OnlineMethod.directDebit =>
        'Autorisez le prélèvement sur la page du prestataire',
    };
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: method.label,
      child: InkWell(
        onTap: onPick,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          color: selected ? const Color(0x0F1A6F84) : null,
          child: Row(
            spacing: 10,
            children: [
              SpIco(
                icon: method == OnlineMethod.card ? SpIcons.pay : SpIcons.sepa,
                size: 32,
                radius: 10,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(method.label, style: SpText.strong),
                    Text(detail, style: SpText.tiny),
                  ],
                ),
              ),
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? HomeColors.accent : _control,
                    width: selected ? 6 : 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const PayRecap({
  super.key,
  required final int count,
  required final String method,
  required final Money? total,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        KvTable(
          rows: [
            KvEntry('Échéances', payCount(count)),
            KvEntry('Moyen de paiement', method),
          ],
        ),
        SizedBox(height: 1, child: ColoredBox(color: SpColors.line)),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            children: [
              Flexible(
                child: Text(
                  'Total à payer',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SpText.strong,
                ),
              ),
              const Spacer(),
              Text(
                total?.text ?? '—',
                style: SpText.amount.copyWith(fontSize: 20, height: 28 / 20),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String payCount(int n) => '$n ${n > 1 ? 'échéances' : 'échéance'}';

/// Reçu du paiement : bandeau d'accent, montant, références.
class const PayTicket({
  super.key,
  required final OnlinePayment payment,
  required final StatusPart status,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final at = payment.confirmedAt ?? payment.createdAt;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: HomeColors.card,
        border: Border.all(color: SpColors.rule),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 4, child: ColoredBox(color: HomeColors.accent)),
            Padding(padding: const EdgeInsets.all(14), child: _ticketBody(at)),
          ],
        ),
      ),
    );
  }

  Widget _ticketBody(DateTime at) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          children: [
            const Expanded(child: SpCap(text: 'Reçu de paiement')),
            Flexible(flex: 2, child: StatusLine(parts: [status])),
          ],
        ),
        Text(
          payment.amount.text,
          style: SpText.amount.copyWith(fontSize: 24, height: 30 / 24),
        ),
        KvTable(
          rows: [
            KvEntry(
              'Paiement n°',
              'OP-${payment.id.replaceAll('-', '').substring(0, 8).toUpperCase()}',
            ),
            KvEntry(
              payment.confirmedAt == null ? 'Commencé le' : 'Date',
              Formatters.dateTime(at.toLocal()),
            ),
            KvEntry('Moyen', payment.method.label),
            KvEntry('Échéances', payCount(payment.installmentIds.length)),
          ],
        ),
      ],
    );
  }
}

/// Pastille d'issue de 64 px : succès, attente ou échec.
class const PayOutcome({super.key, required final OnlinePaymentStatus status})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final (
      IconData icon,
      StatusTone tone,
      String title,
      String text,
    ) = switch (status) {
      OnlinePaymentStatus.succeeded => (
        SpIcons.checkCircle,
        StatusTone.info,
        'Paiement confirmé',
        'Merci, votre paiement a bien été reçu.',
      ),
      OnlinePaymentStatus.pending => (
        SpIcons.pay,
        StatusTone.info,
        'En attente de paiement',
        'Terminez le règlement sur la page du prestataire.',
      ),
      OnlinePaymentStatus.processing => (
        SpIcons.pay,
        StatusTone.info,
        'En cours de confirmation',
        'Le résultat s’affichera ici dès que le prestataire l’aura confirmé.',
      ),
      OnlinePaymentStatus.failed => (
        SpIcons.warning,
        StatusTone.error,
        'Paiement refusé',
        'Aucun montant n’a été prélevé. Vous pouvez réessayer.',
      ),
      OnlinePaymentStatus.cancelled => (
        SpIcons.cancelled,
        StatusTone.neutral,
        'Paiement annulé',
        'Aucun montant n’a été prélevé.',
      ),
      OnlinePaymentStatus.expired => (
        SpIcons.warning,
        StatusTone.warn,
        'Paiement expiré',
        'Le délai est dépassé. Vous pouvez recommencer.',
      ),
    };
    return Column(
      spacing: 12,
      children: [
        SpIco(icon: icon, tone: tone, size: 64, radius: 32, glyph: 34),
        Column(
          spacing: 2,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: SpText.strong.copyWith(fontSize: 17, height: 24 / 17),
              ),
            ),
            Text(text, textAlign: TextAlign.center, style: SpText.support),
          ],
        ),
      ],
    );
  }
}
