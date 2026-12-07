import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_choice_chip.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../models/report_option.dart';
import '../viewmodels/new_request_viewmodel.dart';
import '../widgets/report_fields.dart';
import 'request_detail_screen.dart';

class const NewRequestScreen({super.key}) extends StatefulWidget {
  @override
  State<NewRequestScreen> createState() => _NewRequestScreenState();
}

class _NewRequestScreenState() extends State<NewRequestScreen> {
  static const natureMissing = 'Choisissez la nature du problème.';

  final _formKey = GlobalKey<FormState>();
  final _natureKey = GlobalKey();
  final _detailsKey = GlobalKey();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _room = TextEditingController();
  final _availability = TextEditingController();
  bool _natureMissing = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _room.dispose();
    _availability.dispose();
    super.dispose();
  }

  Future<void> _reveal(GlobalKey key) async {
    final target = key.currentContext;
    if (target == null) return;
    await Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 250),
      alignment: 0.1,
    );
  }

  Future<void> _submit(NewRequestViewModel viewModel) async {
    final natureMissing = viewModel.nature == null;
    final fieldsValid = _formKey.currentState!.validate();
    setState(() => _natureMissing = natureMissing);
    if (natureMissing) return _reveal(_natureKey);
    if (!fieldsValid) return _reveal(_detailsKey);
    final created = await viewModel.submit(
      title: _title.text,
      description: _description.text,
      room: _room.text,
      availability: _availability.text,
    );
    if (created == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Demande envoyée. Ajoutez une photo pour aider l’équipe.',
        ),
      ),
    );
    unawaited(
      Navigator.pushReplacementNamed<Object?, Object?>(
        context,
        RouteName.tenantRequest,
        arguments: ResourceArgs(created.id, tab: RequestDetailScreen.photosTab),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<NewRequestViewModel>();
    final ready = viewModel.option != null;
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: context.palette.textMuted);
    return SubPageScaffold(
      title: 'Signaler un problème',
      fallbackRoute: RouteName.tenantRequests,
      footer: ready
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.xs,
              children: [
                AppButton(
                  label: 'Envoyer la demande',
                  expanded: true,
                  loading: viewModel.submitting,
                  onPressed: () => _submit(viewModel),
                ),
                Text(
                  'Vous pourrez ajouter des photos juste après l’envoi.',
                  textAlign: TextAlign.center,
                  style: muted,
                ),
              ],
            )
          : null,
      body: AsyncBody<List<ReportOption>>(
        state: viewModel.state,
        onRetry: viewModel.load,
        isEmpty: (options) => options.isEmpty,
        emptyTitle: 'Signalement indisponible',
        emptyMessage: 'Aucun bail actif ne permet de signaler un problème depuis ce compte.',
        builder: (context, options) => Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (options.length > 1) ...[
                  const SectionLabel(title: 'Logement concerné'),
                  ChipRow(
                    children: [
                      for (final option in options)
                        AppChoiceChip(
                          label: option.label,
                          selected: viewModel.option == option,
                          onSelected: () => viewModel.selectLease(option),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.section),
                ],
                if (viewModel.option case final option?) ...[
                  SectionLabel(
                    key: _natureKey,
                    title: 'Quel est le problème ?',
                  ),
                  NatureGrid(
                    natures: option.natures,
                    selected: viewModel.nature,
                    onSelected: (nature) {
                      viewModel.selectNature(nature);
                      if (_natureMissing) {
                        setState(() => _natureMissing = false);
                      }
                    },
                    error: _natureMissing
                        ? natureMissing
                        : viewModel.fieldError('nature_term_id'),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  SectionLabel(key: _detailsKey, title: 'Décrivez-le'),
                  AppTextField(
                    label: 'Titre',
                    placeholder: 'Ex. : Fuite sous l’évier',
                    controller: _title,
                    maxLength: 120,
                    textInputAction: TextInputAction.next,
                    validator: (v) =>
                        Validators.required(v, message: 'Titre obligatoire') ??
                        ((v ?? '').trim().length < 3
                            ? '3 caractères minimum'
                            : null),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'Description',
                    placeholder:
                        'Ex. : De l’eau coule sous l’évier depuis ce matin',
                    controller: _description,
                    maxLines: 4,
                    maxLength: 1000,
                    validator: (v) => Validators.required(
                      v,
                      message: 'Description obligatoire',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  const SectionLabel(title: 'Où et quand ?'),
                  if (viewModel.placeChoice) ...[
                    PlacePicker(
                      units: option.units,
                      selectedUnit: viewModel.unit,
                      commonAreaAllowed: option.commonAreaAllowed,
                      commonArea: viewModel.commonArea,
                      onUnit: viewModel.selectUnit,
                      onCommonArea: viewModel.selectCommonArea,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  if (!viewModel.commonArea) ...[
                    AppTextField(
                      label: 'Pièce (facultatif)',
                      placeholder: 'Ex. : Cuisine',
                      controller: _room,
                      maxLength: 80,
                    ),
                    RoomSuggestions(controller: _room),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  AppTextField(
                    label: 'Vos disponibilités (facultatif)',
                    placeholder: 'Ex. : En semaine après 18 h',
                    controller: _availability,
                    maxLength: 200,
                  ),
                  const SizedBox(height: AppSpacing.section),
                  SectionLabel(
                    title: 'Urgence',
                    trailing: Text('Facultatif', style: muted),
                  ),
                  UrgencyPicker(
                    selected: viewModel.urgency,
                    onChanged: viewModel.selectUrgency,
                  ),
                ],
                if (viewModel.error case final message?) ...[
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
