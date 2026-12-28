import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../kit/kit_buttons.dart';
import '../../../kit/kit_fields.dart';
import '../../../kit/kit_overlays.dart';
import '../../../kit/kit_style.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_enums.dart';
import 'lease_detail_atoms.dart';

typedef LeaseNoteSaver = Future<String?> Function(String? note);

/// Feuille « Note interne » : le garant n'est qu'affiché, le serveur ne
/// modifie pas sa ligne. Renvoie `true` si la note a été enregistrée.
Future<bool?> showLeaseEditSheet(
  BuildContext context, {
  required Lease lease,
  required LeaseNoteSaver onSave,
}) => showKitSheet<bool>(
  context,
  builder: (_) => _EditSheet(lease: lease, onSave: onSave),
);

class const _EditSheet({
  required final Lease lease,
  required final LeaseNoteSaver onSave,
}) extends StatefulWidget {
  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState() extends State<_EditSheet> {
  late final TextEditingController _note;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _note = TextEditingController(text: widget.lease.note ?? '');
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final text = _note.text.trim();
    final before = (widget.lease.note ?? '').trim();
    if (text == before) {
      Navigator.of(context).pop(false);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await widget.onSave(text.isEmpty ? null : text);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KitSheetTitle('Note interne'),
        Flexible(
          child: KitSheetBody(
            children: [
              _Guarantors(lines: widget.lease.parties),
              KitFieldGroup(
                children: [
                  KitFieldColumn(
                    label: 'Note',
                    child: KitTextField(
                      controller: _note,
                      hint: 'Visible uniquement par l’agence',
                      maxLines: 4,
                      maxLength: 5000,
                      capitalization: TextCapitalization.sentences,
                    ),
                  ),
                ],
              ),
              if (_error != null) Text(_error!, style: KitText.error),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: LeaseOutlineButton(
                      label: 'Annuler',
                      onPressed: _busy
                          ? null
                          : () => Navigator.of(context).pop(false),
                    ),
                  ),
                  Expanded(
                    child: KitButton(
                      label: 'Enregistrer',
                      busy: _busy,
                      onPressed: _save,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class const _Guarantors({required final List<LeasePartyLine> lines})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final open = lines
        .where((l) => l.isOpen && l.role == PartyRole.guarantor)
        .toList();
    if (open.isEmpty) return Text('Aucun garant', style: KitText.sub);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        for (final line in open)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Garant', style: KitText.tiny),
              Text(line.party.label, style: KitText.title),
              Text(
                'Plafond de garantie : '
                '${line.guarantee?.limit.text ?? 'Sans plafond'}',
                style: KitText.sub,
              ),
              if (line.guarantee?.endsOn case final end?)
                Text(
                  'Fin de garantie : ${DateFormat('dd/MM/yyyy').format(end)}',
                  style: KitText.sub,
                ),
            ],
          ),
      ],
    );
  }
}
