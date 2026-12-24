import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../kit/kit_controls.dart';
import '../../../kit/kit_dock.dart';
import '../../../kit/kit_fields.dart';
import '../../../kit/kit_frame.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../models/import_results.dart';
import '../viewmodels/tenant_import_viewmodel.dart';
import '../widgets/import_column_fields.dart';
import '../widgets/import_file_drop.dart';
import '../widgets/import_icons.dart';
import '../widgets/import_result_views.dart';
import '../widgets/import_steps.dart';

class const TenantImportScreen({super.key}) extends StatefulWidget {
  @override
  State<TenantImportScreen> createState() => _TenantImportScreenState();
}

class _TenantImportScreenState() extends State<TenantImportScreen> {
  final _sheet = TextEditingController();
  final _row = TextEditingController();
  final _name = TextEditingController();
  final _first = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  late final TenantImportViewModel _model;

  @override
  void initState() {
    super.initState();
    _model = context.read<TenantImportViewModel>();
    _sync();
    _model.addListener(_sync);
  }

  void _sync() {
    _put(_sheet, _model.sheet);
    _put(_row, _model.firstRow);
    _put(_name, _model.nameColumn);
    _put(_first, _model.firstNameColumn);
    _put(_email, _model.emailColumn);
    _put(_phone, _model.phoneColumn);
    _put(_address, _model.addressColumn);
  }

  void _put(TextEditingController controller, String value) {
    if (controller.text != value) controller.text = value;
  }

  @override
  void dispose() {
    _model.removeListener(_sync);
    for (final controller in [
      _sheet,
      _row,
      _name,
      _first,
      _email,
      _phone,
      _address,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<TenantImportViewModel>();
    final outcome = model.outcome;
    return KitScreen(
      title: 'Importer des locataires',
      dock: _dock(context, model, outcome),
      body: Column(
        children: [
          ImportSteps(done: outcome != null),
          Expanded(
            child: KitList(
              children: switch (outcome) {
                null => _form(model),
                final ImportSuccess success => [
                  ImportSuccessView(result: success),
                ],
                final ImportFailure failure => [
                  ImportFailureView(result: failure),
                ],
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _dock(
    BuildContext context,
    TenantImportViewModel model,
    ImportOutcome? outcome,
  ) => switch (outcome) {
    null => KitDock(
      primaryLabel: 'Importer',
      primaryIcon: ImportIcons.upload,
      primaryBusy: model.busy,
      onPrimary: model.submit,
    ),
    ImportSuccess() => KitDock(
      primaryLabel: 'Voir les locataires',
      onPrimary: () => Navigator.of(context).pop(true),
    ),
    ImportFailure() => KitDock(
      primaryLabel: 'Modifier l’import',
      onPrimary: model.backToForm,
      primaryBusy: false,
      left: model.canForce
          ? KitDockAction(
              label: 'Autoriser les doublons et réimporter',
              onPressed: model.busy ? null : () => model.submit(force: true),
            )
          : null,
    ),
  };

  List<Widget> _form(TenantImportViewModel model) => [
    const KitSection(title: 'Fichier'),
    ImportFileDrop(
      name: model.file?.name,
      summary: model.fileSummary,
      onTap: model.choose,
    ),
    if (model.fileMessage != null)
      Text(model.fileMessage!, style: KitText.error),
    KitFieldGroup(
      children: [
        KitFieldRow(
          label: 'Nom de la feuille',
          required: true,
          error: model.sheetMessage,
          child: KitTextField(
            controller: _sheet,
            hint: 'Ex. Locataires',
            semanticLabel: 'Nom de la feuille',
            invalid: model.sheetMessage != null,
            onChanged: (value) => model.update(sheet: value),
          ),
        ),
        KitFieldRow(
          label: 'Première ligne de locataire',
          required: true,
          error: model.rowMessage,
          child: KitTextField(
            controller: _row,
            hint: '2',
            semanticLabel: 'Première ligne de locataire',
            keyboardType: TextInputType.number,
            invalid: model.rowMessage != null,
            onChanged: (value) => model.update(firstRow: value),
          ),
        ),
      ],
    ),
    const KitSection(title: 'Colonnes du fichier'),
    KitCard(
      gap: 2,
      children: [
        ImportColumnRow(
          label: 'Nom',
          required: true,
          controller: _name,
          semanticLabel: 'Colonne du nom',
          invalid: model.nameMessage != null,
          onChanged: (value) => model.update(nameColumn: value),
        ),
        ImportColumnRow(
          label: 'Prénom',
          controller: _first,
          semanticLabel: 'Colonne du prénom',
          onChanged: (value) => model.update(firstNameColumn: value),
        ),
        ImportColumnRow(
          label: 'E-mail',
          controller: _email,
          semanticLabel: 'Colonne de l’e-mail',
          onChanged: (value) => model.update(emailColumn: value),
        ),
        ImportColumnRow(
          label: 'Téléphone',
          controller: _phone,
          semanticLabel: 'Colonne du téléphone',
          onChanged: (value) => model.update(phoneColumn: value),
        ),
        ImportColumnRow(
          label: 'Adresse',
          controller: _address,
          semanticLabel: 'Colonne de l’adresse',
          onChanged: (value) => model.update(addressColumn: value),
        ),
        if (model.nameMessage != null)
          Text(model.nameMessage!, style: KitText.error),
      ],
    ),
    KitCard(
      children: [
        KitSwitchRow(
          title: 'Autoriser les doublons',
          subtitle:
              'Créer aussi les fiches qui ressemblent à une fiche existante',
          value: model.allowDuplicates,
          onChanged: model.setAllowDuplicates,
        ),
      ],
    ),
    const KitNote(
      icon: ImportIcons.info,
      text: 'Tout ou rien : une ligne refusée annule l’import. 500 lignes au maximum par fichier.',
    ),
    if (model.failure != null)
      Semantics(
        liveRegion: true,
        child: Text(model.failure!, style: KitText.error),
      ),
  ];
}
