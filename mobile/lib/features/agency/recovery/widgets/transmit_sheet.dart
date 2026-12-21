import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../tenants/models/tenant_summary.dart';

typedef PartySearch = Future<List<PartySummary>> Function(String text);

class const TransmitCommand({
  required final PartySummary recipient,
  required final int validDays,
}) {}

/// Choix du destinataire d'un dossier (huissier, avocat, assureur…) parmi les
/// contacts de l'agence, puis durée de validité du lien de téléchargement.
class const TransmitSheet({super.key, required final PartySearch search})
    extends StatefulWidget {
  @override
  State<TransmitSheet> createState() => _TransmitSheetState();
}

class _TransmitSheetState() extends State<TransmitSheet> {
  final _query = TextEditingController();
  Timer? _debounce;
  List<PartySummary> _results = const [];
  PartySummary? _chosen;
  String? _error;
  bool _searching = false;
  int _validDays = 7;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    _debounce?.cancel();
    if (text.trim().length < 2) {
      setState(() => _results = const []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () => _run(text));
  }

  Future<void> _run(String text) async {
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final found = await widget.search(text);
      if (!mounted || _query.text != text) return;
      setState(() => _results = found.where((p) => p.email != null).toList());
    } on Exception catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final chosen = _chosen;
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: context.palette.textMuted);
    return FormSheet(
      title: 'Transmettre le dossier',
      submitLabel: 'Envoyer le lien',
      error: chosen == null && _error != null ? _error : null,
      onSubmit: () {
        if (chosen == null) {
          setState(() => _error = 'Choisissez un destinataire.');
          return;
        }
        Navigator.of(context)
            .pop(TransmitCommand(recipient: chosen, validDays: _validDays));
      },
      children: [
        if (chosen == null) ...[
          AppTextField(
            label: 'Destinataire',
            placeholder: 'Ex. : Étude Martin, huissier',
            controller: _query,
            onChanged: _onChanged,
          ),
          if (_searching)
            const LinearProgressIndicator(minHeight: 2)
          else if (_results.isEmpty && _query.text.trim().length >= 2)
            Text(
              'Aucun contact avec une adresse e-mail. Créez-le dans les contacts.',
              style: muted,
            ),
          for (final party in _results)
            CompactRow(
              title: party.name,
              subtitle: party.email,
              onTap: () => setState(() {
                _chosen = party;
                _error = null;
              }),
            ),
        ] else ...[
          InlineMessage(
            message: '${chosen.name} · ${chosen.email}',
            tone: PillTone.info,
          ),
          AppButton(
            label: 'Changer de destinataire',
            style: AppButtonStyle.ghost,
            onPressed: () => setState(() => _chosen = null),
          ),
        ],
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
