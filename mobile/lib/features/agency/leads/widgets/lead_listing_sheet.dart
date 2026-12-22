import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../kit/kit_buttons.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_style.dart';
import '../models/lead_listing_option.dart';
import '../viewmodels/lead_form_viewmodel.dart';
import 'lead_atoms.dart';
import 'lead_icons.dart';

Future<LeadListingOption?> showLeadListingSheet(
  BuildContext context, {
  required LeadFormViewModel viewModel,
  required String? selectedId,
}) => showKitSheet<LeadListingOption>(
  context,
  builder: (sheet) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, _) {
      final options = viewModel.state.dataOrNull;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const KitSheetTitle('Sélectionner une propriété'),
          Flexible(
            child: SingleChildScrollView(
              child: switch (viewModel.state) {
                _ when options != null && options.isEmpty => const Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Text(
                    'Aucune annonce disponible. Créez une annonce pour y rattacher un lead.',
                    style: KitText.sub,
                  ),
                ),
                _ when options != null => Column(
                  children: [
                    for (var i = 0; i < options.length; i++)
                      _OptionRow(
                        option: options[i],
                        first: i == 0,
                        selected: options[i].id == selectedId,
                        onTap: () => Navigator.of(sheet).pop(options[i]),
                      ),
                  ],
                ),
                Failed<List<LeadListingOption>>(:final message) => Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(message, style: KitText.error),
                      KitTextButton(
                        label: 'Réessayer',
                        onPressed: viewModel.load,
                      ),
                    ],
                  ),
                ),
                _ => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
              },
            ),
          ),
          KitSheetOption(
            label: 'Annuler',
            icon: LeadIcons.cancel,
            color: KitColors.text2,
            onTap: () => Navigator.of(sheet).pop(),
          ),
        ],
      );
    },
  ),
);

class const _OptionRow({
  required final LeadListingOption option,
  required final bool first,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: [option.title, ?option.city].join(', '),
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: first
              ? null
              : const Border(top: BorderSide(color: KitColors.line)),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              spacing: 10,
              children: [
                const LeadThumb(),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        option.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: KitText.title.copyWith(fontSize: 13),
                      ),
                      if (option.city != null)
                        Text(option.city!, style: KitText.tiny),
                    ],
                  ),
                ),
                if (selected)
                  const Icon(LeadIcons.done, size: 18, color: KitColors.okDark),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
