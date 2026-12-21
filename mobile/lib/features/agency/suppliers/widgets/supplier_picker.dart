import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/api_client.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/skeleton.dart';
import '../models/supplier_profile.dart';
import '../services/suppliers_service.dart';
import '../viewmodels/supplier_picker_viewmodel.dart';

/// Prestataire choisi : [partyId] sert à l'assignation et aux filtres des
/// interventions, [profileId] ouvre la fiche prestataire.
class const PickedSupplier({
  required final String partyId,
  required final String profileId,
  required final String name,
  required final bool preferred,
}) {}

/// Feuille de choix d'un prestataire actif de l'agence : recherche par nom,
/// « Afficher plus » au-delà de 20 résultats. Retourne null si fermée.
Future<PickedSupplier?> showSupplierPicker(
  BuildContext context, {
  required String organization,
  String? selectedPartyId,
}) => showAppSheet<PickedSupplier>(
  context,
  builder: (_) => ChangeNotifierProvider(
    create: (c) => SupplierPickerViewModel(
      SuppliersService(c.read<ApiClient>()),
      organization,
    )..load(),
    child: SupplierPickerSheet(selectedPartyId: selectedPartyId),
  ),
);

class const SupplierPickerSheet({super.key, final String? selectedPartyId})
    extends StatefulWidget {
  @override
  State<SupplierPickerSheet> createState() => _SupplierPickerSheetState();
}

class _SupplierPickerSheetState() extends State<SupplierPickerSheet> {
  final _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    _query.addListener(
      () => context.read<SupplierPickerViewModel>().search(_query.text),
    );
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SupplierPickerViewModel>();
    final theme = Theme.of(context);
    final children = switch (viewModel.state) {
      Failed<List<SupplierProfile>>(:final message) => [
        InlineMessage(message: message),
        AppButton(
          label: 'Réessayer',
          style: AppButtonStyle.ghost,
          onPressed: viewModel.load,
        ),
      ],
      Loaded<List<SupplierProfile>>() => _loaded(context, viewModel),
      _ => [const Skeleton(kind: SkeletonKind.compact)],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Text('Choisir un prestataire', style: theme.textTheme.titleLarge),
        AppTextField(
          label: 'Rechercher',
          placeholder: 'Nom du prestataire',
          controller: _query,
        ),
        ...children,
      ],
    );
  }

  List<Widget> _loaded(
    BuildContext context,
    SupplierPickerViewModel viewModel,
  ) {
    final theme = Theme.of(context);
    final visible = viewModel.visible;
    if (visible.isEmpty) {
      return [
        Text(
          viewModel.matches.isEmpty && viewModel.query.isNotEmpty
              ? 'Aucun prestataire actif ne correspond à cette recherche.'
              : 'Aucun prestataire actif. Ajoutez-en un depuis l’annuaire.',
          style: theme.textTheme.bodyMedium,
        ),
      ];
    }
    return [
      RuledGroup(
        children: [
          for (final profile in visible)
            InfoCard(
              semanticLabel: profile.name,
              onTap: () => Navigator.of(context).pop(
                PickedSupplier(
                  partyId: profile.partyId,
                  profileId: profile.id,
                  name: profile.name,
                  preferred: profile.preferred,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      profile.name,
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                  if (profile.preferred)
                    Text(
                      'Préféré',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: context.palette.link,
                      ),
                    ),
                  if (profile.partyId == widget.selectedPartyId)
                    Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.sm),
                      child: Icon(
                        Icons.check_rounded,
                        size: AppSpacing.icon,
                        color: context.palette.link,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
      if (viewModel.hasMore)
        Align(
          alignment: Alignment.centerLeft,
          child: AppButton(
            label: 'Afficher plus',
            style: AppButtonStyle.ghost,
            onPressed: viewModel.showMore,
          ),
        ),
    ];
  }
}
