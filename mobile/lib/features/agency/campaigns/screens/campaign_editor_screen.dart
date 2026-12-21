import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/reauth/guarded_write.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/campaign.dart';
import '../models/campaign_audience.dart';
import '../models/campaign_codes.dart';
import '../models/campaign_rules.dart';
import '../viewmodels/campaign_editor_viewmodel.dart';
import '../widgets/audience_picker.dart';
import '../widgets/campaign_feedback.dart';
import '../widgets/merge_field_chips.dart';

class const CampaignEditorScreen({super.key}) extends StatefulWidget {
  @override
  State<CampaignEditorScreen> createState() => _CampaignEditorScreenState();
}

class _CampaignEditorScreenState() extends State<CampaignEditorScreen> {
  static const _fieldKeys = {'subject', 'body'};

  final _form = GlobalKey<FormState>();
  late final TextEditingController _subject;
  late final TextEditingController _body;
  Map<String, List<String>> _fieldErrors = const {};
  String? _error;

  @override
  void initState() {
    super.initState();
    final campaign = context.read<CampaignEditorViewModel>().campaign;
    _subject = TextEditingController(text: campaign?.subject ?? '');
    _body = TextEditingController(text: campaign?.body ?? '');
  }

  @override
  void dispose() {
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _submit(CampaignEditorViewModel viewModel) async {
    if (viewModel.saving) return;
    setState(() {
      _fieldErrors = const {};
      _error = null;
    });
    if (!_form.currentState!.validate()) return;
    final outcome = await guardedWrite<Campaign>(
      context,
      () => viewModel.save(subject: _subject.text, body: _body.text),
    );
    if (!mounted) return;
    switch (outcome) {
      case GuardedDone(:final value) when value is Campaign:
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Brouillon enregistré.')));
        Navigator.of(context).pop(value);
      case GuardedDone() || GuardedCancelled():
        break;
      case GuardedRefused():
        await _refused(viewModel, outcome);
    }
  }

  Future<void> _refused(
    CampaignEditorViewModel viewModel,
    GuardedRefused refusal,
  ) async {
    final code = refusal.code;
    if (code == CampaignCodes.versionConflict) return _reload(viewModel);
    final special =
        refusal.status == 403 &&
        (code == CampaignCodes.featureNotInPlan ||
            code == CampaignCodes.twoFactorRequired);
    if (special) return showCampaignRefusal(context, refusal);
    final extra = [
      for (final entry in refusal.fieldErrors.entries)
        if (!_fieldKeys.contains(entry.key)) ...entry.value,
    ];
    setState(() {
      _fieldErrors = refusal.fieldErrors;
      _error = refusal.fieldErrors.isEmpty
          ? refusal.message
          : extra.isEmpty
          ? null
          : extra.join(' ');
    });
    _form.currentState?.validate();
  }

  Future<void> _reload(CampaignEditorViewModel viewModel) async {
    final outcome = await guardedWrite<Campaign>(
      context,
      viewModel.reloadCampaign,
    );
    if (!mounted) return;
    switch (outcome) {
      case GuardedDone(:final value) when value is Campaign:
        _subject.text = value.subject;
        _body.text = value.body ?? '';
        setState(() => _error = CampaignCodes.versionConflictMessage);
      case GuardedDone() || GuardedCancelled():
        break;
      case GuardedRefused(:final message):
        setState(() => _error = message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<CampaignEditorViewModel>();
    return SubPageScaffold(
      title: viewModel.editing ? 'Modifier la diffusion' : 'Nouvelle diffusion',
      fallbackRoute: RouteName.agencyCampaigns,
      footer: viewModel.state.dataOrNull == null
          ? null
          : AppButton(
              label: viewModel.editing
                  ? 'Enregistrer les modifications'
                  : 'Enregistrer le brouillon',
              expanded: true,
              loading: viewModel.saving,
              onPressed: () => _submit(viewModel),
            ),
      body: AsyncBody<List<AudienceOption>>(
        skeleton: SkeletonKind.detail,
        state: viewModel.state,
        onRetry: viewModel.load,
        isEmpty: (options) => options.isEmpty,
        emptyTitle: 'Diffusion impossible',
        emptyMessage: 'Aucune audience n’est disponible pour cette agence.',
        builder: (context, options) => _fields(context, viewModel, options),
      ),
    );
  }

  Widget _fields(
    BuildContext context,
    CampaignEditorViewModel viewModel,
    List<AudienceOption> options,
  ) {
    final audienceError = [
      ...?_fieldErrors['audience'],
      ...?_fieldErrors['building_ids'],
    ].firstOrNull;
    return Form(
      key: _form,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error case final message?) ...[
              InlineMessage(message: message),
              const SizedBox(height: AppSpacing.md),
            ],
            AppTextField(
              label: 'Objet',
              placeholder: 'Ex. : Coupure d’eau mardi',
              controller: _subject,
              maxLength: CampaignRules.maxSubjectLength,
              textInputAction: TextInputAction.next,
              validator: (value) =>
                  Validators.required(value, message: 'Objet obligatoire') ??
                  Validators.maxLength(value, CampaignRules.maxSubjectLength) ??
                  _fieldErrors['subject']?.firstOrNull,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Message',
              placeholder: 'Bonjour {{ Prénom }}, …',
              controller: _body,
              maxLines: 8,
              maxLength: CampaignRules.maxBodyLength,
              keyboardType: TextInputType.multiline,
              validator: (value) =>
                  Validators.maxLength(value, CampaignRules.maxBodyLength) ??
                  _fieldErrors['body']?.firstOrNull,
            ),
            const SizedBox(height: AppSpacing.md),
            MergeFieldChips(audience: viewModel.audience, controller: _body),
            const SizedBox(height: AppSpacing.section),
            AudiencePicker(
              viewModel: viewModel,
              options: options,
              error: audienceError,
            ),
            const SizedBox(height: AppSpacing.section),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Annonce dans l’application'),
              subtitle: const Text(
                'Les destinataires retrouvent aussi la diffusion dans leurs annonces, en plus de l’e-mail. Toujours active avec une pièce jointe.',
              ),
              value: viewModel.copyToHistory,
              onChanged: viewModel.setCopyToHistory,
            ),
          ],
        ),
      ),
    );
  }
}
