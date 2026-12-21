import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/app_clock.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../capture/capture_models.dart';
import '../widgets/inspection_meta_fields.dart';
import '../widgets/signature_pad.dart';
import '../widgets/signature_refusal_sheet.dart';

/// Recueil de la signature d'un signataire : pavé tactile ou refus motivé.
/// Renvoie le signataire mis à jour, ou rien si l'écran est quitté.
class const SignatureScreen({
  super.key,
  required final CaptureSignature signature,
}) extends StatefulWidget {
  @override
  State<SignatureScreen> createState() => _SignatureScreenState();
}

class _SignatureScreenState() extends State<SignatureScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pad = SignaturePadController();
  late final _name = TextEditingController(text: widget.signature.name);
  late final _capacity = TextEditingController(text: widget.signature.capacity);
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _pad.dispose();
    _name.dispose();
    _capacity.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_pad.hasDrawn) {
      setState(() => _error = 'Faites signer dans le cadre avant de valider.');
      return;
    }
    final today = context.read<AppClock>().now();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final image = await _pad.export();
      if (!mounted) return;
      if (image == null) {
        setState(
          () =>
              _error = 'La signature n’a pas pu être enregistrée. Recommencez.',
        );
        return;
      }
      Navigator.of(context).pop(
        CaptureSignature(
          name: _name.text.trim(),
          capacity: _capacity.text.trim(),
          image: image,
          decidedOn: DateTime(today.year, today.month, today.day),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _refuse() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final reason = await showAppSheet<String>(
      context,
      builder: (_) => const SignatureRefusalSheet(),
    );
    if (reason == null || !mounted) return;
    final today = context.read<AppClock>().now();
    Navigator.of(context).pop(
      CaptureSignature(
        name: _name.text.trim(),
        capacity: _capacity.text.trim(),
        refusalReason: reason,
        decidedOn: DateTime(today.year, today.month, today.day),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SubPageScaffold(
      title: 'Signature',
      fallbackRoute: '/',
      body: Form(
        key: _formKey,
        child: ListenableBuilder(
          listenable: _pad,
          builder: (context, child) => ListView(
            physics: _pad.isDrawing
                ? const NeverScrollableScrollPhysics()
                : null,
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [child!],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: 'Nom du signataire',
                placeholder: 'Ex. : Marie Dupont',
                controller: _name,
                validator: InspectionMetaFields.name,
                maxLength: 120,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'Qualité',
                placeholder: 'Ex. : Locataire',
                controller: _capacity,
                validator: InspectionMetaFields.capacity,
                maxLength: 60,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Signature', style: theme.textTheme.labelLarge),
              const SizedBox(height: AppSpacing.sm),
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: context.palette.borderStrong),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SignaturePad(controller: _pad),
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Signez au doigt ou au stylet dans le cadre.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: context.palette.textMuted,
                      ),
                    ),
                  ),
                  ListenableBuilder(
                    listenable: _pad,
                    builder: (_, _) => TextButton(
                      onPressed: _pad.hasDrawn ? _pad.clear : null,
                      child: const Text('Effacer'),
                    ),
                  ),
                ],
              ),
              if (_error case final message?) ...[
                const SizedBox(height: AppSpacing.md),
                InlineMessage(message: message),
              ],
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'Valider la signature',
                expanded: true,
                loading: _saving,
                onPressed: _saving ? null : _confirm,
              ),
              const SizedBox(height: AppSpacing.sm),
              Align(
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: context.palette.onDangerSoft,
                  ),
                  onPressed: _saving ? null : _refuse,
                  child: const Text('Le signataire refuse de signer'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
