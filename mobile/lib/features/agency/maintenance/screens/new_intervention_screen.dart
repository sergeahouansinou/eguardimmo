import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../models/agency_intervention.dart';
import '../../models/intervention_commands.dart';
import '../models/form_references.dart';
import '../viewmodels/new_intervention_viewmodel.dart';
import '../widgets/unit_field.dart';
import '../widgets/unit_picker_sheet.dart';

class const NewInterventionScreen({
  super.key,
  required final String organization,
}) extends StatefulWidget {
  @override
  State<NewInterventionScreen> createState() => _NewInterventionScreenState();
}

class _NewInterventionScreenState() extends State<NewInterventionScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _room = TextEditingController();
  final _availability = TextEditingController();
  UnitOption? _unit;
  NatureTerm? _nature;
  bool _commonArea = false;
  InterventionPriority _priority = InterventionPriority.normal;
  ReportedUrgency? _urgency;
  String? _unitError;
  String? _refusal;
  Map<String, List<String>> _fieldErrors = const {};

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _room.dispose();
    _availability.dispose();
    super.dispose();
  }

  String? _server(String key) => _fieldErrors[key]?.first;

  String? _lengthRule(
    String? value,
    String label,
    int min,
    int max,
    String key,
  ) {
    final text = (value ?? '').trim();
    if (text.length < min) return '$label : $min caractères minimum.';
    if (text.length > max) return '$label : $max caractères maximum.';
    return _server(key);
  }

  Future<void> _pickUnit(NewInterventionViewModel model) async {
    final picked = await showUnitPicker(
      context,
      organization: widget.organization,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _unit = picked;
      _unitError = null;
    });
    await model.selectUnit(picked.id);
  }

  NewIntervention? _command(NewInterventionViewModel model) {
    final unit = _unit;
    final nature = _nature;
    if (unit == null) {
      setState(() => _unitError = 'Choisissez le lot concerné.');
      return null;
    }
    final context = model.context;
    if (_commonArea && context?.leaseId == null && context?.mandateId == null) {
      setState(
        () => _unitError = 'Ce lot n’a ni bail ni mandat actif : impossible de viser les parties communes.',
      );
      return null;
    }
    if (nature == null) {
      setState(() => _refusal = 'Choisissez la nature de l’intervention.');
      return null;
    }
    return NewIntervention(
      natureTermId: nature.id,
      title: _title.text.trim(),
      description: _description.text.trim(),
      unitId: _commonArea ? null : unit.id,
      leaseId: _commonArea ? context?.leaseId : null,
      mandateId: _commonArea && context?.leaseId == null
          ? context?.mandateId
          : null,
      commonArea: _commonArea,
      room: _room.text.trim(),
      availability: _availability.text.trim(),
      priority: _priority,
      reportedUrgency: _urgency,
    );
  }

  Future<void> _submit(NewInterventionViewModel model) async {
    setState(() {
      _refusal = null;
      _fieldErrors = const {};
      _unitError = null;
    });
    final valid = _form.currentState!.validate();
    final command = _command(model);
    if (!valid || command == null) return;
    final result = await model.create(command);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Intervention créée. Ajoutez des photos si besoin.'),
          ),
        );
        await Navigator.pushReplacementNamed<Object?, Object?>(
          context,
          RouteName.agencyIntervention,
          arguments: ResourceArgs(model.createdId!, tab: 5),
        );
      case WriteRefused(:final message, :final fieldErrors):
        setState(() {
          _refusal = message;
          _fieldErrors = fieldErrors;
        });
        _form.currentState!.validate();
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<NewInterventionViewModel>();
    final theme = Theme.of(context);
    return SubPageScaffold(
      title: 'Nouvelle intervention',
      fallbackRoute: RouteName.agencyInterventions,
      footer: AppButton(
        label: 'Créer l’intervention',
        expanded: true,
        loading: model.busy,
        onPressed: () => _submit(model),
      ),
      body: AsyncBody<List<NatureTerm>>(
        state: model.state,
        onRetry: model.load,

        builder: (context, natures) => Form(
          key: _form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                UnitField(
                  unit: _unit,
                  context: model.context,
                  loading: model.contextLoading,
                  failure: model.contextFailure,
                  error: _unitError,
                  onPick: () => _pickUnit(model),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _commonArea,
                  title: const Text('Parties communes de l’immeuble'),
                  onChanged: (value) => setState(() => _commonArea = value),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('Nature', style: theme.textTheme.labelLarge),
                const SizedBox(height: AppSpacing.sm),
                ChoiceWrap(
                  children: [
                    for (final nature in natures)
                      AppChoiceChip(
                        label: nature.label,
                        selected: nature == _nature,
                        onSelected: () => setState(() => _nature = nature),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Titre',
                  placeholder: 'Ex. : Fuite sous l’évier de la cuisine',
                  controller: _title,
                  maxLength: 120,
                  validator: (v) => _lengthRule(v, 'Titre', 3, 120, 'title'),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Description',
                  placeholder: 'Ex. : l’eau coule depuis hier soir, robinet d’arrêt fermé',
                  controller: _description,
                  maxLines: 4,
                  maxLength: 1000,
                  validator: (v) =>
                      _lengthRule(v, 'Description', 3, 1000, 'description'),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Pièce (facultatif)',
                  placeholder: 'Ex. : cuisine',
                  controller: _room,
                  maxLength: 80,
                  validator: (_) => _server('room'),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Disponibilités (facultatif)',
                  placeholder: 'Ex. : en semaine après 17 h',
                  controller: _availability,
                  maxLength: 200,
                  validator: (_) => _server('availability'),
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Priorité', style: theme.textTheme.labelLarge),
                const SizedBox(height: AppSpacing.sm),
                ChoiceWrap(
                  children: [
                    for (final priority in InterventionPriority.values)
                      AppChoiceChip(
                        label: priority.label,
                        selected: priority == _priority,
                        onSelected: () => setState(() => _priority = priority),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Urgence signalée', style: theme.textTheme.labelLarge),
                const SizedBox(height: AppSpacing.sm),
                ChoiceWrap(
                  children: [
                    AppChoiceChip(
                      label: 'Non précisée',
                      selected: _urgency == null,
                      onSelected: () => setState(() => _urgency = null),
                    ),
                    for (final urgency in ReportedUrgency.values)
                      AppChoiceChip(
                        label: urgency.label,
                        selected: urgency == _urgency,
                        onSelected: () => setState(() => _urgency = urgency),
                      ),
                  ],
                ),
                if (_refusal case final message?) ...[
                  const SizedBox(height: AppSpacing.md),
                  InlineMessage(message: message),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
