import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/reauth/guarded_write.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/nav_tile.dart';
import '../../../../core/widgets/ruled.dart';
import '../models/legal_identity.dart';
import '../models/organization.dart';
import '../models/organization_labels.dart';
import '../viewmodels/organization_viewmodel.dart';
import 'choice_sheet.dart';
import 'legal_creation_sheet.dart';
import 'legal_sheets.dart';
import 'organization_write.dart';

const _missing = 'Non renseigné';

class const LegalIdentitySection({
  super.key,
  required final Organization organization,
  required final LegalIdentity? identity,
  required final bool canEdit,
  required final ValueChanged<String?> onFailure,
}) extends StatelessWidget {
  LegalSave _save(BuildContext context) {
    final viewModel = context.read<OrganizationViewModel>();
    return (sheetContext, next) => guardedWrite<LegalIdentity>(
      sheetContext,
      () => viewModel.saveLegalIdentity(next),
    );
  }

  Future<void> _edit(
    BuildContext context,
    Future<bool> Function(LegalSave save) open,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    onFailure(null);
    if (await open(_save(context))) {
      messenger.showSnackBar(const SnackBar(content: Text('Enregistré.')));
    }
  }

  Future<void> _chooseRegime(
    BuildContext context,
    LegalIdentity current,
  ) async {
    final chosen = await showChoiceSheet<VatRegime>(
      context,
      title: 'Régime de TVA',
      selected: current.vatRegime,
      options: [
        for (final regime in VatRegime.values)
          ChoiceOption(value: regime, label: regime.label),
      ],
    );
    if (chosen == null || chosen == current.vatRegime || !context.mounted) {
      return;
    }
    await _persist(
      context,
      current.withTax(
        vatNumber: current.vatNumber,
        vatRegime: chosen,
        vatOnDebits: current.vatOnDebits,
        paymentTermsDays: current.paymentTermsDays,
      ),
    );
  }

  Future<void> _chooseDebits(
    BuildContext context,
    LegalIdentity current,
  ) async {
    final chosen = await showChoiceSheet<bool>(
      context,
      title: 'TVA sur les débits',
      selected: current.vatOnDebits,
      options: const [
        ChoiceOption(value: true, label: 'Oui'),
        ChoiceOption(value: false, label: 'Non'),
      ],
    );
    if (chosen == null || chosen == current.vatOnDebits || !context.mounted) {
      return;
    }
    await _persist(
      context,
      current.withTax(
        vatNumber: current.vatNumber,
        vatRegime: current.vatRegime,
        vatOnDebits: chosen,
        paymentTermsDays: current.paymentTermsDays,
      ),
    );
  }

  Future<void> _persist(BuildContext context, LegalIdentity next) async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await organizationWrite<LegalIdentity>(
      context,
      () => context.read<OrganizationViewModel>().saveLegalIdentity(next),
      onFailure: onFailure,
    );
    if (saved) {
      messenger.showSnackBar(const SnackBar(content: Text('Enregistré.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = identity;
    if (current == null) {
      return _Missing(
        canEdit: canEdit,
        onCreate: () => _edit(
          context,
          (save) => showCreationSheet(
            context,
            country: organization.country,
            save: save,
          ),
        ),
      );
    }
    final currency = organization.currency;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Block(
          id: 'company',
          title: 'Société',
          canEdit: canEdit,
          onEdit: () => _edit(
            context,
            (save) => showCompanySheet(
              context,
              current: current,
              currency: currency,
              save: save,
            ),
          ),
          rows: [
            _row('Raison sociale', current.legalName),
            _row('Forme juridique', current.legalForm),
            _row('SIREN', current.siren),
            _row('SIRET', current.siret),
            _row('Ville du RCS', current.registryCity),
            _row(
              'Capital social',
              current.shareCapital == null
                  ? null
                  : Formatters.money(current.shareCapital!, currency: currency),
            ),
          ],
        ),
        _Block(
          id: 'address',
          title: 'Adresse',
          canEdit: canEdit,
          onEdit: () => _edit(
            context,
            (save) => showAddressSheet(context, current: current, save: save),
          ),
          rows: [
            _row('Adresse', current.address.line1),
            _row('Complément', current.address.line2),
            _row('Code postal', current.address.postalCode),
            _row('Ville', current.address.city),
            _row('Pays', OrganizationLabels.country(current.address.country)),
          ],
        ),
        _Block(
          id: 'contact',
          title: 'Coordonnées',
          canEdit: canEdit,
          onEdit: () => _edit(
            context,
            (save) => showContactSheet(context, current: current, save: save),
          ),
          rows: [
            _row('Téléphone', current.phone),
            _row('E-mail de contact', current.contactEmail),
          ],
        ),
        _TaxBlock(
          identity: current,
          canEdit: canEdit,
          onVatNumber: () => _edit(
            context,
            (save) => showVatNumberSheet(context, current: current, save: save),
          ),
          onPaymentTerms: () => _edit(
            context,
            (save) =>
                showPaymentTermsSheet(context, current: current, save: save),
          ),
          onRegime: () => _chooseRegime(context, current),
          onDebits: () => _chooseDebits(context, current),
        ),
        _Block(
          id: 'professional',
          title: 'Carte professionnelle et garantie',
          canEdit: canEdit,
          onEdit: () => _edit(
            context,
            (save) => showProfessionalSheet(
              context,
              current: current,
              currency: currency,
              save: save,
            ),
          ),
          rows: [
            _row('Carte professionnelle', current.professionalCardNumber),
            _row('Délivrée par', current.professionalCardIssuer),
            _row('Garant', current.guaranteeProvider),
            _row(
              'Montant garanti',
              current.guaranteeAmount == null
                  ? null
                  : Formatters.money(
                      current.guaranteeAmount!,
                      currency: currency,
                    ),
            ),
          ],
        ),
      ],
    );
  }
}

Widget _row(String label, String? value) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
  child: KeyValueRow(label: label, value: value ?? _missing),
);

class const _Block({
  required final String id,
  required final String title,
  required final bool canEdit,
  required final VoidCallback onEdit,
  required final List<Widget> rows,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.section),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          title: title,
          trailing: canEdit
              ? AppButton(
                  key: ValueKey('edit-$id'),
                  label: 'Modifier',
                  style: AppButtonStyle.ghost,
                  onPressed: onEdit,
                )
              : null,
        ),
        RuledGroup(children: rows),
      ],
    ),
  );
}

class const _TaxBlock({
  required final LegalIdentity identity,
  required final bool canEdit,
  required final VoidCallback onVatNumber,
  required final VoidCallback onPaymentTerms,
  required final VoidCallback onRegime,
  required final VoidCallback onDebits,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final vatNumber = identity.vatNumber ?? _missing;
    final terms = identity.paymentTermsDays == null
        ? _missing
        : '${identity.paymentTermsDays} jours';
    final debits = identity.vatOnDebits ? 'Oui' : 'Non';
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.section),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel(title: 'TVA et paiement'),
          RuledGroup(
            children: canEdit
                ? [
                    NavTile(
                      icon: Icons.receipt_long_outlined,
                      title: 'Numéro de TVA',
                      subtitle: vatNumber,
                      onTap: onVatNumber,
                    ),
                    NavTile(
                      icon: Icons.percent_rounded,
                      title: 'Régime de TVA',
                      subtitle: identity.vatRegime.label,
                      onTap: onRegime,
                    ),
                    NavTile(
                      icon: Icons.swap_horiz_rounded,
                      title: 'TVA sur les débits',
                      subtitle: debits,
                      onTap: onDebits,
                    ),
                    NavTile(
                      icon: Icons.schedule_rounded,
                      title: 'Délai de paiement',
                      subtitle: terms,
                      onTap: onPaymentTerms,
                    ),
                  ]
                : [
                    _row('Numéro de TVA', identity.vatNumber),
                    _row('Régime de TVA', identity.vatRegime.label),
                    _row('TVA sur les débits', debits),
                    _row('Délai de paiement', terms == _missing ? null : terms),
                  ],
          ),
        ],
      ),
    );
  }
}

class const _Missing({
  required final bool canEdit,
  required final VoidCallback onCreate,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.section),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel(title: 'Identité légale'),
          Text(
            'L’identité légale de l’agence n’est pas encore renseignée.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
          if (canEdit) ...[
            const SizedBox(height: AppSpacing.md),
            AppButton(
              key: const ValueKey('create-legal-identity'),
              label: 'Renseigner l’identité légale',
              style: AppButtonStyle.outline,
              onPressed: onCreate,
            ),
          ],
        ],
      ),
    );
  }
}
