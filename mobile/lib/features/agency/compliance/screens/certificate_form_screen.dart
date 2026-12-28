import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/date_wheel.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/certificate_subject.dart';
import '../models/compliance_scope.dart';
import '../models/subject_option.dart';
import '../services/compliance_service.dart';
import '../services/subject_lookup_service.dart';
import '../viewmodels/certificate_form_seed_viewmodel.dart';
import '../viewmodels/certificate_form_viewmodel.dart';
import '../widgets/attachment_field.dart';
import '../widgets/dynamic_fields.dart';
import '../widgets/form_fields.dart';
import '../widgets/option_sheet.dart';
import '../widgets/subject_picker_sheet.dart';

/// Création (sans argument) ou renouvellement (`ResourceArgs`) d'une pièce.
/// Le formulaire n'existe qu'une fois les types lus.
class const CertificateFormScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final seed = context.watch<CertificateFormSeedViewModel>();
    final renewing = seed.renewingId != null;
    return SubPageScaffold(
      title: renewing ? 'Renouveler la pièce' : 'Nouvelle pièce',
      fallbackRoute: RouteName.agencyCompliance,
      body: AsyncBody<CertificateFormSeed>(
        state: seed.state,
        onRetry: seed.load,
        builder: (context, data) => _FormBody(seed: data),
      ),
    );
  }
}

class const _FormBody({required final CertificateFormSeed seed})
    extends StatefulWidget {
  @override
  State<_FormBody> createState() => _FormBodyState();
}

class _FormBodyState() extends State<_FormBody> {
  late final CertificateFormViewModel _form;
  late final TextEditingController _reference;

  @override
  void initState() {
    super.initState();
    final seed = widget.seed;
    _form = CertificateFormViewModel(
      context.read<ComplianceService>(),
      context.read<ComplianceScope>().organization,
      seed.types,
      context.read<AppClock>().now(),
      renewing: seed.renewing,
      subject: seed.subject,
      issuer: seed.issuer,
    );
    final preset = seed.types.where((t) => t.id == seed.typeId).firstOrNull;
    if (preset != null) _form.selectType(preset);
    _reference = TextEditingController(text: _form.reference);
  }

  @override
  void dispose() {
    _reference.dispose();
    _form.dispose();
    super.dispose();
  }

  Future<void> _pickType() async {
    final choice = await showOptionSheet<String>(
      context,
      title: 'Type de pièce',
      selected: _form.type?.id,
      options: [
        for (final type in _form.types)
          SheetOption(value: type.id, label: type.label),
      ],
    );
    if (choice == null) return;
    _form.selectType(_form.types.firstWhere((t) => t.id == choice));
  }

  Future<void> _pickSubject() async {
    final picked = await showSubjectSheet(
      context,
      title: 'Objet de la pièce',
      service: context.read<SubjectLookupService>(),
      organization: context.read<ComplianceScope>().organization,
      kinds: [
        for (final kind in SubjectKind.values)
          if (kind.selectable) kind,
      ],
    );
    if (picked != null) _form.selectSubject(picked);
  }

  Future<void> _pickIssuer() async {
    final picked = await showSubjectSheet(
      context,
      title: 'Émetteur',
      service: context.read<SubjectLookupService>(),
      organization: context.read<ComplianceScope>().organization,
      kinds: const [SubjectKind.party],
    );
    if (picked != null) _form.selectIssuer(picked);
  }

  Future<void> _pickDate({
    required DateTime? current,
    required DateTime first,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final now = context.read<AppClock>().now();
    final initial = current ?? now;
    final picked = await showWheelDate(
      context: context,
      initialDate: initial.isBefore(first) ? first : initial,
      firstDate: first,
      lastDate: DateTime(now.year + 30, 12, 31),
    );
    if (picked != null) onPicked(picked);
  }

  Future<void> _submit() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final saved = await _form.submit();
    if (saved == null || !mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          _form.isRenewal ? 'Pièce renouvelée.' : 'Pièce enregistrée.',
        ),
      ),
    );
    await navigator.pushReplacementNamed<Object?, Object?>(
      RouteName.agencyCertificate,
      arguments: ResourceArgs(saved.id),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _form,
    builder: (context, _) => _content(context),
  );

  Widget _content(BuildContext context) {
    final form = _form;
    final type = form.type;
    final busy = form.busy;
    final renewal = form.isRenewal;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              if (renewal)
                const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.lg),
                  child: InlineMessage(
                    message: 'La pièce actuelle sera remplacée par cette nouvelle version.',
                    tone: PillTone.info,
                  ),
                ),
              SelectField(
                label: 'Type de pièce',
                placeholder: 'Choisir un type',
                value: type?.label,
                error: form.errorOf('type'),
                onTap: renewal || busy ? null : _pickType,
              ),
              const SizedBox(height: AppSpacing.lg),
              SelectField(
                label: 'Objet',
                placeholder: 'Choisir l’objet concerné',
                value: form.currentSubject == null
                    ? null
                    : _subjectText(form.currentSubject!),
                error: form.errorOf('subject'),
                onTap: renewal || busy ? null : _pickSubject,
              ),
              const SizedBox(height: AppSpacing.lg),
              LabeledTextField(
                label: 'Référence',
                optional: true,
                placeholder: 'Ex. : DPE-2026-118',
                controller: _reference,
                maxLength: 120,
                enabled: !busy,
                error: form.errorOf('reference'),
                onChanged: form.setReference,
              ),
              const SizedBox(height: AppSpacing.lg),
              SelectField(
                label: 'Émetteur',
                optional: true,
                placeholder: 'Choisir un tiers',
                value: form.currentIssuer?.title,
                error: form.errorOf('issuer_party_id'),
                onTap: busy ? null : _pickIssuer,
                onClear: busy ? null : () => form.selectIssuer(null),
              ),
              const SizedBox(height: AppSpacing.lg),
              SelectField(
                label: 'Date d’émission',
                placeholder: 'Choisir une date',
                value: Formatters.dateLong(form.issuedOn),
                error: form.errorOf('issued_on'),
                icon: Icons.calendar_today_outlined,
                onTap: busy
                    ? null
                    : () => _pickDate(
                        current: form.issuedOn,
                        first: DateTime(2000),
                        onPicked: form.setIssuedOn,
                      ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SelectField(
                label: 'Date d’échéance',
                optional: true,
                placeholder: 'Calculée selon le type de pièce',
                value: form.expiresOn == null
                    ? null
                    : Formatters.dateLong(form.expiresOn!),
                error: form.errorOf('expires_on'),
                icon: Icons.calendar_today_outlined,
                onTap: busy
                    ? null
                    : () => _pickDate(
                        current: form.expiresOn,
                        first: form.issuedOn,
                        onPicked: form.setExpiresOn,
                      ),
                onClear: busy ? null : () => form.setExpiresOn(null),
              ),
              if (type != null && type.fields.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xl),
                DynamicFields(key: ValueKey(type.id), type: type, form: form),
              ],
              const SizedBox(height: AppSpacing.xl),
              AttachmentField(
                attachment: form.attachment,
                onChanged: form.attach,
                optional: renewal,
                error: form.errorOf('file'),
                enabled: !busy,
              ),
              if (form.formError case final message?) ...[
                const SizedBox(height: AppSpacing.lg),
                InlineMessage(message: message),
              ],
            ],
          ),
        ),
        _Footer(form: form, onSubmit: _submit),
      ],
    );
  }

  static String _subjectText(SubjectOption option) =>
      option.title.isEmpty ? option.subject.kind.label : option.short;
}

class const _Footer({
  required final CertificateFormViewModel form,
  required final VoidCallback onSubmit,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.screenGutter),
    child: AppButton(
      label: form.busy ? form.stage.label : 'Enregistrer',
      expanded: true,
      loading: form.busy,
      onPressed: form.busy ? null : onSubmit,
    ),
  );
}
