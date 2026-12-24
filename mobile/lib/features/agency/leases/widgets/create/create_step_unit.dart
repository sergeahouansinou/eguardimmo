import 'package:flutter/material.dart';

import '../../../kit/kit_buttons.dart';
import '../../../kit/kit_fields.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../../models/lease_create_form.dart';
import '../../services/lease_errors.dart';
import '../../viewmodels/lease_create_viewmodel.dart';
import 'create_atoms.dart';
import 'create_regime_list.dart';

class const CreateStepUnit({
  super.key,
  required final LeaseCreateViewModel viewModel,
  required final bool invalidUnit,
  required final VoidCallback onPickUnit,
  required final VoidCallback onAllUnits,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final form = viewModel.form;
    final unit = form.unit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KitSection(title: 'Type de bail'),
        const SizedBox(height: 8),
        _regimes(),
        KitSection(
          title: 'Logement',
          trailing: CreateLink(
            label: 'Tous les biens',
            icon: KitIcons.chevronRight,
            onTap: onAllUnits,
            style: KitText.link.copyWith(fontSize: 13),
          ),
        ),
        const SizedBox(height: 8),
        KitFieldGroup(
          children: [
            CreatePickRow(
              placeholder: 'Choisir un logement',
              semanticLabel: 'Logement',
              value: unit?.name,
              subtitle: unit?.propertyName,
              invalid: invalidUnit && unit == null,
              onTap: onPickUnit,
            ),
          ],
        ),
      ],
    );
  }

  Widget _regimes() {
    if (viewModel.form.unit == null) {
      return const KitNote(
        icon: CreateIcons.info,
        text:
            'Les types de bail proposés dépendent du pays du logement : '
            'choisissez d’abord le logement.',
      );
    }
    if (viewModel.regimesLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (viewModel.jurisdictionUnsupported) {
      return const KitNote(
        text: LeaseErrors.jurisdictionUnsupported,
        color: KitColors.error,
      );
    }
    final failure = viewModel.regimesError;
    if (failure != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(failure, style: KitText.error),
          KitTextButton(label: 'Réessayer', onPressed: viewModel.reloadRegimes),
        ],
      );
    }
    return CreateRegimeList(
      regimes: viewModel.regimes,
      selectedKey: viewModel.form.regime?.key,
      onSelected: viewModel.chooseRegime,
    );
  }
}
