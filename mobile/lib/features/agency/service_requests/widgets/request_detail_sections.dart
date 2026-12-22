import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../models/agency_intervention.dart';
import '../../models/intervention_detail.dart';
import '../../shared/planche/planche.dart';
import '../models/request_enums.dart';
import 'request_card.dart';

/// En-tête de la fiche : badges et référence, objet, description.
class const RequestSummary(
  final InterventionDetail detail, {
  super.key,
  final String? nature,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 6,
            children: [
              Expanded(
                child: PlancheBadgeRow(
                  badges: [
                    requestStatusBadge(detail.status),
                    if (nature != null) PlancheBadge(label: nature!),
                    requestPriorityBadge(detail.priority),
                  ],
                ),
              ),
              Flexible(
                child: Text(
                  detail.summary.reference,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PlancheText.t3,
                ),
              ),
            ],
          ),
          Text(
            detail.summary.title,
            style: PlancheText.heading.copyWith(fontSize: 15, height: 21 / 15),
          ),
          Text(detail.description, style: PlancheText.t2),
        ],
      ),
    );
  }
}

/// « Informations » : lot, pièce, origine, dates, urgence et disponibilités.
class const RequestInfo(final InterventionDetail detail, {super.key})
    extends StatelessWidget {
  String get _lot {
    final city = detail.place?.address.city;
    final unit = detail.summary.unitLabel.split(' · ').last;
    return city == null || city.isEmpty ? unit : '$unit · $city';
  }

  @override
  Widget build(BuildContext context) {
    final urgency = RequestUrgencyView.parse(detail.reportedUrgency);
    final qualified = detail.responsibility != Responsibility.undetermined;
    return PlancheCard(
      child: PlancheKvrList(
        rows: [
          ('Lot', _lot),
          if (detail.room != null) ('Pièce', detail.room!),
          (
            'Origine',
            detail.summary.reportedByTenant
                ? 'Signalée par le locataire'
                : 'Saisie par l’équipe',
          ),
          ('Signalée le', Formatters.dateLong(detail.summary.reportedOn)),
          if (urgency != null) ('Urgence signalée', urgency.label),
          if (detail.availability != null)
            ('Disponibilités', detail.availability!),
          if (qualified) ('Responsabilité', detail.responsibility.label),
          if (qualified && detail.dueOn != null)
            ('Échéance', Formatters.dateLong(detail.dueOn!)),
        ],
      ),
    );
  }
}

class const RequestTenants(final List<DetailTenant> tenants, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheCard(
      child: Column(
        children: [
          for (final tenant in tenants)
            PlancheKvrList(
              rows: [
                ('Nom', tenant.name),
                if (tenant.phone != null) ('Téléphone', tenant.phone!),
                if (tenant.email != null) ('E-mail', tenant.email!),
              ],
            ),
        ],
      ),
    );
  }
}

/// « Affectation » : mandant et prestataire.
class const RequestAssignment(final InterventionDetail detail, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final supplier = detail.summary.supplierName;
    return PlancheCard(
      child: Column(
        children: [
          PlancheKvr(
            label: 'Mandant',
            value: detail.summary.mandantName ?? '—',
          ),
          PlancheKvr(
            label: 'Prestataire',
            value: supplier ?? 'Non assigné',
            valueColor: supplier == null ? PlancheColors.muted : null,
            divider: false,
          ),
        ],
      ),
    );
  }
}

class const RequestClosingNote(final InterventionDetail detail, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final note = detail.declineNote;
    return PlancheCard(
      boxed: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          PlancheNote(
            text: detail.status == InterventionStatus.cancelled
                ? 'Demande annulée'
                : 'Demande classée sans suite',
            icon: PlancheIcons.checkCircle,
          ),
          if (note != null && note.isNotEmpty)
            Text(note, style: PlancheText.t2),
        ],
      ),
    );
  }
}
