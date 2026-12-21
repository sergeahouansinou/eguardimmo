import 'package:flutter/material.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../tenants/models/tenant_summary.dart';

typedef BailiffLoader = Future<List<PartySummary>> Function();
typedef BailiffCreator = Future<PartySummary> Function(
  String name,
  String email,
);

class const TransmitCommand({
  required final PartySummary recipient,
  required final int validDays,
}) {}

/// Choix du commissaire de justice destinataire du dossier, ou création
/// d'un nouveau contact, puis durée de validité du lien de téléchargement.
class const TransmitSheet({
  super.key,
  required final BailiffLoader loadBailiffs,
  required final BailiffCreator createBailiff,
}) extends StatefulWidget {
  @override
  State<TransmitSheet> createState() => _TransmitSheetState();
}

class _TransmitSheetState() extends State<TransmitSheet> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  late Future<List<PartySummary>> _bailiffs = widget.loadBailiffs();
  PartySummary? _chosen;
  bool _adding = false;
  bool _saving = false;
  String? _error;
  int _validDays = 7;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    if (name.isEmpty ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _error = 'Saisissez un nom et une adresse e-mail valide.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final created = await widget.createBailiff(name, email);
      if (!mounted) return;
      setState(() {
        _chosen = created;
        _adding = false;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  List<Widget> _picker(List<PartySummary> bailiffs, TextStyle? muted) {
    if (_adding || bailiffs.isEmpty) {
      return [
        if (bailiffs.isEmpty && !_adding)
          Text(
            'Aucun commissaire de justice avec une adresse e-mail dans vos contacts.',
            style: muted,
          ),
        AppTextField(
          label: 'Nom du commissaire de justice',
          placeholder: 'Ex. : SCP Martin & associés',
          controller: _name,
        ),
        AppTextField(
          label: 'Adresse e-mail',
          placeholder: 'Ex. : etude@martin-huissiers.fr',
          controller: _email,
          keyboardType: TextInputType.emailAddress,
        ),
        AppButton(
          label: 'Enregistrer le contact',
          style: AppButtonStyle.outline,
          expanded: true,
          loading: _saving,
          onPressed: _create,
        ),
        if (bailiffs.isNotEmpty)
          AppButton(
            label: 'Choisir un contact existant',
            style: AppButtonStyle.ghost,
            onPressed: () => setState(() => _adding = false),
          ),
      ];
    }
    return [
      for (final bailiff in bailiffs)
        CompactRow(
          title: bailiff.name,
          subtitle: bailiff.email,
          onTap: () => setState(() {
            _chosen = bailiff;
            _error = null;
          }),
        ),
      AppButton(
        label: 'Ajouter un commissaire de justice',
        style: AppButtonStyle.ghost,
        onPressed: () => setState(() => _adding = true),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final chosen = _chosen;
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: context.palette.textMuted);
    return FormSheet(
      title: 'Transmettre le dossier',
      submitLabel: 'Envoyer le lien',
      error: _error,
      onSubmit: () {
        if (chosen == null) {
          setState(() => _error = 'Choisissez un destinataire.');
          return;
        }
        Navigator.of(context)
            .pop(TransmitCommand(recipient: chosen, validDays: _validDays));
      },
      children: [
        if (chosen != null) ...[
          InlineMessage(
            message: '${chosen.name} · ${chosen.email}',
            tone: PillTone.info,
          ),
          AppButton(
            label: 'Changer de destinataire',
            style: AppButtonStyle.ghost,
            onPressed: () => setState(() {
              _chosen = null;
              _bailiffs = widget.loadBailiffs();
            }),
          ),
        ] else
          FutureBuilder<List<PartySummary>>(
            future: _bailiffs,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const InlineMessage(
                      message:
                          'Impossible de charger vos commissaires de justice.',
                    ),
                    AppButton(
                      label: 'Réessayer',
                      style: AppButtonStyle.ghost,
                      onPressed: () =>
                          setState(() => _bailiffs = widget.loadBailiffs()),
                    ),
                  ],
                );
              }
              final bailiffs = snapshot.data;
              if (bailiffs == null) {
                return const LinearProgressIndicator(minHeight: 2);
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _picker(bailiffs, muted),
              );
            },
          ),
        Text('Validité du lien', style: Theme.of(context).textTheme.labelLarge),
        ChoiceWrap(
          children: [
            for (final days in const [7, 15, 30])
              AppChoiceChip(
                label: '$days jours',
                selected: days == _validDays,
                onSelected: () => setState(() => _validDays = days),
              ),
          ],
        ),
      ],
    );
  }
}
