import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled_facts.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/register_contact.dart';
import '../models/register_document.dart';
import '../models/register_insurance.dart';
import '../models/register_notice.dart';
import 'register_rows.dart';

typedef RegisterFact = (String label, String value, PillTone? tone);

class const RegisterDetailSheet({
  super.key,
  required final String title,
  required final List<RegisterFact> facts,
  final String? subtitle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.md),
        Semantics(
          header: true,
          child: Text(title, style: theme.textTheme.titleLarge),
        ),
        if (subtitle case final subtitle?) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(
            subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        RuledFacts(
          children: [
            for (final (label, value, tone) in facts)
              KeyValueRow(label: label, value: value, tone: tone),
          ],
        ),
      ],
    );
  }
}

Future<void> _open(
  BuildContext context,
  String title,
  List<RegisterFact> facts, {
  String? subtitle,
}) => showAppSheet<void>(
  context,
  builder: (_) =>
      RegisterDetailSheet(title: title, subtitle: subtitle, facts: facts),
);

String _yesNo(bool value) => value ? 'Oui' : 'Non';

Future<void> showContactDetail(BuildContext context, RegisterContact c) =>
    _open(context, c.displayName, [
      ('Nature', c.kind.label, null),
      if (c.profession case final profession?) ('Profession', profession, null),
      (
        'Catégories',
        c.categories.isEmpty
            ? 'Aucune'
            : c.categories.map((x) => x.label).join(', '),
        null,
      ),
      ('Caution d’un bail', _yesNo(c.isGuarantor), null),
      ('Téléphone', c.phone ?? 'Non renseigné', null),
      ('E-mail', c.email ?? 'Non renseigné', null),
      ('Biens suivis', c.propertiesText, null),
    ]);

Future<void> showInsuranceDetail(BuildContext context, RegisterInsurance i) {
  final address = i.address;
  return _open(context, i.tenantsText, [
    ('État', i.state.label, insuranceTone(i.state)),
    ('Bail', i.leaseReference, null),
    ('Immeuble', i.propertyName, null),
    ('Lot', i.unitReference, null),
    if (address != null) ('Adresse', address.oneLine, null),
    ('Assureur', i.insurer ?? 'Non renseigné', null),
    (
      'Fin de validité',
      i.endsOn == null ? 'Sans échéance connue' : shortDate(i.endsOn),
      null,
    ),
    if (i.pendingSubmission)
      ('Dépôt du locataire', 'À traiter', PillTone.warning),
    if (i.rejected) ('Dernier dépôt', 'Refusé', PillTone.danger),
    (
      'Dernier rappel',
      i.lastRemindedAt == null
          ? 'Aucun'
          : Formatters.dateTime(i.lastRemindedAt!.toLocal()),
      null,
    ),
    if (i.remindAvailableOn case final next?)
      ('Prochain rappel possible', shortDate(next), null),
  ], subtitle: '${i.propertyName} · lot ${i.unitReference}');
}

Future<void> showNoticeDetail(BuildContext context, RegisterNotice n) {
  final address = n.address;
  return _open(context, n.tenantsText, [
    ('État', n.state.label, noticeTone(n.state)),
    ('Bail', n.leaseReference, null),
    if (n.propertyName case final property?) ('Immeuble', property, null),
    if (n.unitReference case final unit?) ('Lot', unit, null),
    if (address != null) ('Adresse', address.oneLine, null),
    if (n.mandant case final mandant?) ('Mandant', mandant.displayName, null),
    ('Préavis reçu le', shortDate(n.receivedOn), null),
    ('Départ prévu le', shortDate(n.departureOn), null),
    if (n.noticeMonths case final months?)
      ('Durée du préavis', '$months mois', null),
    if (n.givenByText case final by?) ('Donné par', by, null),
    if (n.reasonText case final reason?) ('Motif', reason, null),
    if (n.isRequest) ('Origine', 'Demande du locataire', null),
    if (n.submittedBy case final by?) ('Demande déposée par', by, null),
    (
      'État des lieux de sortie',
      n.exitInspection == null
          ? 'Non planifié'
          : n.exitInspection!.performedOn == null
          ? 'Planifié'
          : 'Réalisé le ${shortDate(n.exitInspection!.performedOn)}',
      null,
    ),
  ], subtitle: n.leaseReference);
}

Future<void> showDocumentDetail(BuildContext context, RegisterDocument d) =>
    _open(context, d.fileName, [
      ('Type', d.kind.label, null),
      if (d.description case final description?)
        ('Description', description, null),
      ('Rattachement', d.subjectText, null),
      ('Format', d.mimeType, null),
      ('Taille', Formatters.fileSize(d.sizeBytes), null),
      ('Déposé le', Formatters.dateTime(d.createdAt.toLocal()), null),
      ('Analyse antivirus', d.scanStatus.label, scanTone(d.scanStatus)),
      if (d.sharing case final sharing?) ('Partage', sharing.text, null),
      if (d.archived) ('Statut', 'Archivé', PillTone.neutral),
    ]);
