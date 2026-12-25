import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../display/reservation_format.dart';
import '../models/cancellation_policies.dart';
import '../models/reservation.dart';
import '../models/reservation_status.dart';
import 'reservation_facts.dart';
import 'reservation_icons.dart';
import 'reservation_thumb.dart';

class const ReservationHeaderCard({
  super.key,
  required final Reservation reservation,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final city = r.listing?.city;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        spacing: 12,
        children: [
          const ReservationThumb(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.status.label,
                  style: TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w600,
                    color: r.status.tone,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  r.unitTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KitText.title,
                ),
                Text(
                  [r.reference, ?city].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KitText.tiny,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class const ReservationPendingCard({
  super.key,
  required final Reservation reservation,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final expires = reservation.expiresAt;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        spacing: 10,
        children: [
          SizedBox.square(
            dimension: 24,
            child: Icon(
              ReservationIcons.pending,
              size: 18,
              color: KitColors.night,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Paiement en attente',
                  style: KitText.title.copyWith(fontSize: 13),
                ),
                Text(
                  expires == null
                      ? 'Le voyageur doit encore régler.'
                      : 'Le voyageur a jusqu’au '
                            '${ReservationFormat.dayYearTime(expires)} pour régler.',
                  style: KitText.tiny,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class const ReservationCancelledCard({
  super.key,
  required final Reservation reservation,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final cancelledAt = r.cancelledAt;
    final refund = r.refund;
    final percent = refund == null || r.total.minor == 0
        ? 0
        : (refund.minor * 100 / r.total.minor).round();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 6,
            children: [
              Icon(
                ReservationIcons.cancelled,
                size: 18,
                color: KitColors.error,
              ),
              Text(
                'Réservation annulée',
                style: KitText.title.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: KitColors.error,
                ),
              ),
            ],
          ),
          ReservationFacts(
            rows: [
              if (cancelledAt != null)
                ReservationFact(
                  'Annulée le',
                  ReservationFormat.momentYear(cancelledAt),
                ),
              ReservationFact('Motif', r.cancelReasonLabel),
              ReservationFact(
                'Remboursement',
                !r.isPaid || refund == null
                    ? 'Aucun paiement à rembourser'
                    : '${refund.text} ($percent %)',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class const ReservationTravelerCard({
  super.key,
  required final Reservation reservation,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final name = reservation.travelerFirstName;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        spacing: 10,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: KitColors.card,
                shape: BoxShape.circle,
                border: Border.all(
                  color: EgBrightness.pick(
                    const Color(0xFFBFD8DF),
                    EgTokens.darkBorderToggle,
                  ),
                  width: 1.5,
                ),
              ),
              child: Text(
                name.isEmpty ? '?' : name.substring(0, 1).toUpperCase(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: KitColors.accentDark,
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: KitText.title.copyWith(fontSize: 13)),
                Text(
                  'Les coordonnées complètes sont gérées par la plateforme.',
                  style: KitText.tiny,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class const ReservationStayFacts({
  super.key,
  required final Reservation reservation,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final r = reservation;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: ReservationFacts(
        rows: [
          ReservationFact('Arrivée', ReservationFormat.fullDay(r.checkIn)),
          ReservationFact('Départ', ReservationFormat.fullDay(r.checkOut)),
          ReservationFact('Durée', ReservationFormat.nights(r.nights)),
          ReservationFact('Voyageurs', ReservationFormat.people(r.guests)),
        ],
      ),
    );
  }
}

class const ReservationPriceFacts({
  super.key,
  required final Reservation reservation,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final rate = r.serviceFeeRate;
    final paidAt = r.confirmedAt;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: ReservationFacts(
        rows: [
          ReservationFact(
            '${ReservationFormat.nights(r.nights)} × ${r.nightly.text}',
            r.subtotal.text,
          ),
          ReservationFact(
            rate == null
                ? 'Frais de service'
                : 'Frais de service (${ReservationFormat.percent(rate)} %)',
            r.serviceFee.text,
          ),
          ReservationFact('Total voyageur', r.total.text, bold: true),
          ReservationFact(
            'Paiement',
            paidAt != null
                ? 'Réglé le ${ReservationFormat.momentYear(paidAt)}'
                : r.isCancelled
                ? 'Non réglé'
                : 'À régler',
          ),
        ],
      ),
    );
  }
}

class const ReservationRules({
  super.key,
  required final Reservation reservation,
}) extends StatelessWidget {
  static List<(String, int)> rows(CancellationInfo info) {
    final rules = [...info.rules]
      ..sort((a, b) => b.minDays.compareTo(a.minDays));
    String days(int n) => '$n jour${n > 1 ? 's' : ''}';
    return [
      for (var i = 0; i < rules.length; i++)
        (
          i == 0
              ? '${days(rules[i].minDays)} ou plus avant l’arrivée'
              : 'Entre ${rules[i].minDays} et ${rules[i - 1].minDays} jours avant',
          rules[i].percent,
        ),
      if (rules.isNotEmpty)
        (
          rules.last.minDays == 1
              ? 'Moins de 24 h avant'
              : 'Moins de ${rules.last.minDays} jours avant',
          0,
        ),
    ];
  }

  static String title(CancellationInfo info) =>
      'Politique d’annulation · ${CancellationPolicies.label(info.policy)}';

  static int appliedIndex(CancellationInfo info) {
    final sorted = [...info.rules]
      ..sort((a, b) => b.minDays.compareTo(a.minDays));
    final index = sorted.indexWhere((r) => info.daysUntilArrival >= r.minDays);
    return index < 0 ? sorted.length : index;
  }

  @override
  Widget build(BuildContext context) {
    final info = reservation.cancellation;
    if (info == null) return const SizedBox.shrink();
    final lines = rows(info);
    final applied = appliedIndex(info);
    return KitRegister(
      children: [
        for (var i = 0; i < lines.length; i++)
          ColoredBox(
            color: i == applied
                ? KitColors.accent.withValues(alpha: .1)
                : Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                spacing: 10,
                children: [
                  Flexible(
                    child: Text(lines[i].$1, style: _ruleStyle(i == applied)),
                  ),
                  Text('${lines[i].$2} %', style: _ruleStyle(i == applied)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  static TextStyle _ruleStyle(bool on) => TextStyle(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: on ? FontWeight.w600 : FontWeight.w400,
    color: KitColors.text,
  );
}

class const ReservationHistory({
  super.key,
  required final Reservation reservation,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final r = reservation;
    final paidAt = r.confirmedAt;
    final cancelledAt = r.cancelledAt;
    final entries = [
      (
        'Réservation créée',
        '${ReservationFormat.momentYear(r.createdAt)} · '
            '${r.source == ReservationSource.agency ? 'par l’agence' : 'par le voyageur'}',
        KitColors.control,
      ),
      if (paidAt != null)
        (
          'Paiement reçu',
          '${ReservationFormat.momentYear(paidAt)} · ${r.total.text}',
          KitColors.accent,
        ),
      if (cancelledAt != null)
        (
          'Réservation annulée',
          '${ReservationFormat.momentYear(cancelledAt)} · ${r.cancelReasonLabel}',
          KitColors.error,
        ),
    ];
    return KitRegister(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 0),
          child: Column(
            children: [
              for (var i = 0; i < entries.length; i++)
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (i > 0)
                      Positioned(
                        left: 17,
                        top: -8,
                        height: 16,
                        width: 2,
                        child: ColoredBox(
                          color: EgBrightness.pick(
                            const Color(0xFFDDE4E5),
                            EgTokens.darkBorderDefault,
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 10,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: entries[i].$3,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entries[i].$1,
                                  style: KitText.title.copyWith(fontSize: 13),
                                ),
                                Text(entries[i].$2, style: KitText.tiny),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}
