import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/phone_launcher.dart';
import '../../../../core/services/url_opener.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/section_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/supplier_detail.dart';
import '../models/supplier_profile.dart';
import 'supplier_card.dart';

class const SupplierInfoTab({
  super.key,
  required final SupplierDetail detail,
  required final bool canWrite,
  required final bool busy,
  required final String? writeError,
  required final void Function(SupplierAction action) onAction,
  required final VoidCallback onRetryContact,
  final PhoneLauncher phone = const PhoneLauncher(),
}) extends StatelessWidget {
  static const deletionNotice =
      'Un prestataire n’est jamais supprimé : l’archivage conserve ses '
      'interventions et ses factures.';
  static const archivedNotice =
      'Ce prestataire est archivé. Un prestataire archivé ne peut pas être '
      'réactivé.';

  @override
  Widget build(BuildContext context) {
    final profile = detail.profile;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.section,
      children: [
        SectionCard(
          title: 'Prestataire',
          children: [
            KeyValueRow(label: 'Nom', value: profile.name),
            KeyValueRow(
              label: 'Statut',
              value: profile.status.label,
              tone: supplierTone(profile.status),
            ),
            KeyValueRow(
              label: 'Métiers',
              value: detail.tradeText.isEmpty ? 'Aucun' : detail.tradeText,
            ),
            KeyValueRow(
              label: 'Préféré',
              value: profile.preferred ? 'Oui' : 'Non',
            ),
            KeyValueRow(
              label: 'Délai de paiement',
              value: switch (profile.paymentTermsDays) {
                null => 'Non précisé',
                0 => 'Comptant',
                final days => '$days jours',
              },
            ),
          ],
        ),
        if (profile.internalNote case final note?)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              Text('Note interne', style: theme.textTheme.titleSmall),
              Text(note, style: theme.textTheme.bodyMedium),
            ],
          ),
        _ContactSection(detail: detail, phone: phone, onRetry: onRetryContact),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            Text('Statut du prestataire', style: theme.textTheme.titleSmall),
            Text(
              profile.canArchive ? deletionNotice : archivedNotice,
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.palette.textMuted,
              ),
            ),
            if (writeError case final message?) InlineMessage(message: message),
            if (canWrite && profile.canArchive)
              ActionRow(
                alignment: WrapAlignment.start,
                children: [
                  if (profile.canSuspend)
                    AppButton(
                      label: SupplierAction.suspend.label,
                      style: AppButtonStyle.outline,
                      onPressed: busy
                          ? null
                          : () => onAction(SupplierAction.suspend),
                    ),
                  if (profile.canActivate)
                    AppButton(
                      label: SupplierAction.activate.label,
                      style: AppButtonStyle.outline,
                      onPressed: busy
                          ? null
                          : () => onAction(SupplierAction.activate),
                    ),
                  AppButton(
                    label: 'Archiver ce prestataire',
                    style: AppButtonStyle.dangerOutline,
                    onPressed: busy
                        ? null
                        : () => onAction(SupplierAction.archive),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class const _ContactSection({
  required final SupplierDetail detail,
  required final PhoneLauncher phone,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  void _say(BuildContext context, String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _phone(
    BuildContext context,
    String number, {
    required bool sms,
  }) async {
    if (PhoneLauncher.normalize(number) == null) {
      _say(context, 'Numéro invalide');
      return;
    }
    final opened = sms ? await phone.message(number) : await phone.call(number);
    if (!opened && context.mounted) {
      _say(context, 'Impossible d’ouvrir l’application du téléphone.');
    }
  }

  Future<void> _mail(BuildContext context, String email) async {
    final opened = await context.read<UrlOpener>().open(
      Uri(scheme: 'mailto', path: email),
    );
    if (!opened && context.mounted) {
      _say(context, 'Impossible d’ouvrir l’application de messagerie.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final contact = detail.contact;
    if (contact == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          Text('Coordonnées', style: Theme.of(context).textTheme.titleSmall),
          InlineMessage(
            message: 'Coordonnées non vérifiables : ${detail.contactError}',
            tone: PillTone.warning,
          ),
          AppButton(
            label: 'Réessayer',
            style: AppButtonStyle.ghost,
            onPressed: onRetry,
          ),
        ],
      );
    }
    final email = contact.email;
    final number = contact.phone;
    if (!contact.hasAnyContact) {
      return const SectionCard(
        title: 'Coordonnées',
        children: [
          KeyValueRow(label: 'Annuaire', value: 'Aucune coordonnée renseignée'),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCard(
          title: 'Coordonnées',
          children: [
            if (email != null) KeyValueRow(label: 'E-mail', value: email),
            if (number != null) KeyValueRow(label: 'Téléphone', value: number),
            if (contact.address case final address?)
              KeyValueRow(label: 'Adresse', value: address.oneLine),
          ],
        ),
        if (email != null || number != null)
          ActionRow(
            alignment: WrapAlignment.start,
            children: [
              if (number != null)
                AppButton(
                  label: 'Appeler',
                  style: AppButtonStyle.ghost,
                  onPressed: () => _phone(context, number, sms: false),
                ),
              if (number != null)
                AppButton(
                  label: 'SMS',
                  style: AppButtonStyle.ghost,
                  onPressed: () => _phone(context, number, sms: true),
                ),
              if (email != null)
                AppButton(
                  label: 'Écrire',
                  style: AppButtonStyle.ghost,
                  onPressed: () => _mail(context, email),
                ),
            ],
          ),
      ],
    );
  }
}
