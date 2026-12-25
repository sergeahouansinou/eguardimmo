import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../models/listing_report.dart';
import '../../services/agencies_service.dart';
import '../../services/marketplace_service.dart';
import '../../viewmodels/report_form_viewmodel.dart';
import '../home/home_category_chips.dart';
import '../home/home_segments.dart';
import '../home/home_style.dart';
import '../home/home_toast.dart';

/// Feuille « Signaler cette annonce » ; confirme le résultat par un message
/// bref et renvoie `true` quand le signalement est parti ou déjà enregistré.
Future<bool> showReportSheet(
  BuildContext context, {
  required String listingRef,
}) => _showReport(
  context,
  create: (_) =>
      ReportFormViewModel(context.read<MarketplaceService>(), listingRef),
);

/// Même feuille pour une agence : la cible est fixée à l'agence.
Future<bool> showAgencyReportSheet(
  BuildContext context, {
  required String agencyRef,
}) => _showReport(
  context,
  create: (_) => ReportFormViewModel(
    context.read<MarketplaceService>(),
    agencyRef,
    agencies: context.read<AgenciesService>(),
  ),
);

Future<bool> _showReport(
  BuildContext context, {
  required ReportFormViewModel Function(BuildContext context) create,
}) async {
  final outcome = await showAppSheet<ReportOutcome>(
    context,
    builder: (_) =>
        ChangeNotifierProvider(create: create, child: const ReportSheet()),
  );
  if (outcome == null || !context.mounted) return false;
  showHomeToast(
    context,
    outcome == ReportOutcome.sent
        ? 'Signalement envoyé. Merci de nous aider à maintenir la qualité.'
        : 'Vous avez déjà signalé ce contenu.',
    warning: outcome == ReportOutcome.alreadySent,
    duration: const Duration(milliseconds: 2600),
  );
  return true;
}

class const ReportSheet({super.key}) extends StatefulWidget {
  @override
  State<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState() extends State<ReportSheet> {
  final _details = TextEditingController();

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit(ReportFormViewModel form) async {
    await form.submit();
    final outcome = form.outcome;
    if (outcome != null && mounted) Navigator.of(context).pop(outcome);
  }

  @override
  Widget build(BuildContext context) {
    final form = context.watch<ReportFormViewModel>();
    final theme = Theme.of(context);
    final title = form.target == ReportTarget.listing
        ? 'Signaler cette annonce'
        : 'Signaler cette agence';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Row(
          spacing: AppSpacing.sm,
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                color: Color(0x1AB42318),
                shape: BoxShape.circle,
              ),
              child: SizedBox.square(
                dimension: 40,
                child: Icon(
                  HomeIcons.report,
                  size: 20,
                  color: HomeColors.error,
                ),
              ),
            ),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title, style: theme.textTheme.titleLarge),
              ),
            ),
          ],
        ),
        if (!form.targetFixed)
          HomeSegments<ReportTarget>(
            label: 'Objet du signalement',
            options: [
              for (final target in ReportTarget.values) (target, target.label),
            ],
            selected: form.target,
            allowClear: false,
            onSelected: (target) {
              if (target != null) form.chooseTarget(target);
            },
          ),
        Text(
          'Votre signalement sera examiné par notre équipe de modération.',
          style: theme.textTheme.bodyMedium,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.xs,
          children: [
            Text('Motif du signalement *', style: theme.textTheme.labelLarge),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final reason in ReportReason.values)
                  HomeChoiceChip(
                    label: reason.label,
                    selected: form.reason == reason,
                    danger: true,
                    onTap: () => form.chooseReason(reason),
                  ),
              ],
            ),
            if (form.missingReason)
              Text(
                'Choisissez un motif.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: HomeColors.error,
                ),
              ),
          ],
        ),
        AppTextField(
          label: form.detailsRequired ? 'Détails *' : 'Détails',
          placeholder: 'Précisez votre signalement…',
          controller: _details,
          maxLines: 4,
          maxLength: ReportFormViewModel.detailsMaxLength,
          keyboardType: TextInputType.multiline,
          errorText: form.missingDetails
              ? 'La description est requise pour « Autre raison ».'
              : null,
          onChanged: form.describe,
        ),
        if (form.error != null) InlineMessage(message: form.error!),
        Row(
          spacing: AppSpacing.sm,
          children: [
            Expanded(
              child: AppButton(
                label: 'Annuler',
                style: AppButtonStyle.outline,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: AppButton(
                label: 'Envoyer',
                style: AppButtonStyle.danger,
                loading: form.busy,
                onPressed: () => _submit(form),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
