import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/models/money.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../spaces/formatting/sp_dates.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_layout.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/installment.dart';
import '../models/rent_payment.dart';
import '../viewmodels/installment_detail_viewmodel.dart';
import '../viewmodels/rent_history_viewmodels.dart';
import '../widgets/installment_status.dart';

enum PaymentFilter(final String label) {
  all('Tous'),
  recorded('Enregistrés'),
  cancelled('Annulés'),
}

typedef _Share = (RentPayment payment, Money amount);

/// Écran 192 : « Paiements » d'une échéance.
class const PaymentsScreen({super.key}) extends StatefulWidget {
  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState() extends State<PaymentsScreen> {
  PaymentFilter _filter = PaymentFilter.all;

  Future<void> _refresh(
    InstallmentDetailViewModel detail,
    PaymentsViewModel payments,
  ) => Future.wait([detail.load(), payments.load()]);

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<InstallmentDetailViewModel>();
    final payments = context.watch<PaymentsViewModel>();
    return SpaceDetail(
      title: 'Paiements',
      body: AsyncBody<Installment>(
        skeleton: SkeletonKind.detail,
        state: detail.state,
        onRetry: () => _refresh(detail, payments),
        builder: (context, installment) => AsyncBody<List<RentPayment>>(
          skeleton: SkeletonKind.list,
          state: payments.state,
          onRetry: payments.load,
          builder: (context, all) {
            final mine = <_Share>[
              for (final p in all)
                if (p.allocations?[installment.id] case final share?)
                  (p, share),
            ];
            final unknown = all.any((p) => p.allocations == null);
            final shown = [
              for (final s in mine)
                if (switch (_filter) {
                  PaymentFilter.all => true,
                  PaymentFilter.recorded => !s.$1.cancelled,
                  PaymentFilter.cancelled => s.$1.cancelled,
                })
                  s,
            ];
            final recorded = mine.where((s) => !s.$1.cancelled).length;
            return SpScroll(
              top: 4,
              gap: 12,
              onRefresh: () => _refresh(detail, payments),
              children: [
                _Summary(installment: installment),
                SectionHead(
                  title: 'Paiements reçus',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 12,
                    children: [
                      Flexible(
                        child: Text(
                          '$recorded enregistré${recorded > 1 ? 's' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SpText.tiny,
                        ),
                      ),
                      if (mine.isNotEmpty)
                        Flexible(
                          child: StatusSelect<PaymentFilter>(
                            neutral: PaymentFilter.all,
                            selected: _filter,
                            onSelected: (v) => setState(() => _filter = v),
                            options: [
                              StatusOption(
                                value: PaymentFilter.all,
                                label: 'Tous',
                                count: mine.length,
                              ),
                              StatusOption(
                                value: PaymentFilter.recorded,
                                label: 'Enregistrés',
                                count: recorded,
                              ),
                              StatusOption(
                                value: PaymentFilter.cancelled,
                                label: 'Annulés',
                                count: mine.length - recorded,
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                if (shown.isEmpty)
                  const SpEmpty(
                    icon: SpIcons.pay,
                    title: 'Aucun paiement trouvé',
                    message: 'Aucun paiement n’est rattaché à cette échéance dans cette catégorie.',
                  )
                else
                  RegGroup(
                    children: [for (final s in shown) _PaymentRow(share: s)],
                  ),
                if (unknown)
                  const NoteLine(
                    icon: SpIcons.warning,
                    text: 'Certains paiements n’indiquent pas l’échéance qu’ils règlent : la liste peut être incomplète.',
                  ),
                const NoteLine(
                  icon: SpIcons.info,
                  text: 'Les paiements enregistrés par l’agence ou confirmés par votre banque sont imputés sur l’échéance. Une quittance est émise quand le loyer est soldé.',
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class const _Summary({required final Installment installment})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final i = installment;
    final remaining = i.remaining;
    final reference = i.notice?.number;
    return RegGroup(
      children: [
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      SpDates.monthYear(i.periodStart),
                      style: SpText.strong.copyWith(
                        fontSize: 15,
                        height: 20 / 15,
                      ),
                    ),
                  ),
                  Flexible(
                    flex: 2,
                    child: StatusLine(parts: [i.statusPart, ?i.latePart]),
                  ),
                ],
              ),
              Text(
                '${reference == null ? 'Appel de loyer' : 'Appel de loyer $reference'} · à payer avant le ${SpDates.full(i.dueDate)}',
                style: SpText.tiny,
              ),
              KpiGrid(
                items: [
                  KpiItem(label: 'Total', value: i.total.text),
                  KpiItem(
                    label: 'Payé',
                    value: i.paid?.text ?? '—',
                    color: SpColors.okDark,
                  ),
                  KpiItem(
                    label: 'Reste',
                    value:
                        remaining?.text ??
                        (i.isOpen ? '—' : Money(0, i.total.currency).text),
                    color: HomeColors.error,
                  ),
                ],
              ),
              if (i.isOpen && (remaining?.minor ?? 1) > 0)
                SpButton(
                  label: remaining == null
                      ? 'Payer en ligne'
                      : 'Payer le reste · ${remaining.text}',
                  icon: SpIcons.pay,
                  onPressed: () => Navigator.pushNamed<Object?>(
                    context,
                    RouteName.tenantPayRent,
                    arguments: ResourceArgs(i.lease.id),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class const _PaymentRow({required final _Share share}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final (payment, amount) = share;
    final cancelled = payment.cancelled;
    final note = cancelled
        ? 'Annulé le ${SpDates.full(payment.cancelledOn ?? payment.receivedOn)}'
        : payment.method == PaymentMethod.card
        ? 'Paiement en ligne confirmé'
        : 'Reçu par l’agence';
    return Opacity(
      opacity: cancelled ? .72 : 1,
      child: RegRow(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              spacing: 10,
              children: [
                SpIco(
                  icon: cancelled ? SpIcons.cancelled : SpIcons.recorded,
                  tone: cancelled ? StatusTone.neutral : StatusTone.info,
                  size: 40,
                  radius: 12,
                  glyph: 20,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Paiement du loyer',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SpText.row.copyWith(
                          height: 18 / 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Wrap(
                        spacing: 10,
                        children: [
                          _Meta(
                            SpIcons.calendar,
                            SpDates.full(payment.receivedOn),
                          ),
                          _Meta(SpIcons.pay, payment.method.label),
                        ],
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      amount.text,
                      style: SpText.amount.copyWith(
                        decoration: cancelled
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Row(
              spacing: 8,
              children: [
                Flexible(
                  flex: 2,
                  child: StatusLine(
                    parts: [
                      StatusPart(
                        cancelled ? 'Annulé' : 'Enregistré',
                        cancelled ? StatusTone.neutral : StatusTone.ok,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Text(
                    note,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SpText.tiny,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class const _Meta(final IconData icon, final String text)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      Icon(icon, size: 12, color: HomeColors.muted),
      Flexible(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: SpText.tiny,
        ),
      ),
    ],
  );
}
