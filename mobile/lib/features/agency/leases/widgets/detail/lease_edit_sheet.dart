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

/// Feuille « Modifier garant et notes » : le garant s'affiche tel que le bail
/// le porte (il ne se change qu'en mettant fin à sa ligne puis en ajoutant
/// une partie) ; la note interne s'enregistre. Renvoie `true` si elle l'a été.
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
  late final TextEditingController _guarantor;
  late final TextEditingController _limit;
  late final TextEditingController _ends;
  late final TextEditingController _note;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final line = widget.lease.parties
        .where((l) => l.isOpen && l.role == PartyRole.guarantor)
        .firstOrNull;
    final guarantee = line?.guarantee;
    _guarantor = TextEditingController(text: line?.party.label ?? '');
    _limit = TextEditingController(text: guarantee?.limit.text ?? '');
    _ends = TextEditingController(
      text: guarantee?.endsOn == null
          ? ''
          : DateFormat('dd/MM/yyyy').format(guarantee!.endsOn!),
    );
    _note = TextEditingController(text: widget.lease.note ?? '');
  }

  @override
  void dispose() {
    _guarantor.dispose();
    _limit.dispose();
    _ends.dispose();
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
        const KitSheetTitle('Modifier garant et notes'),
        Flexible(
          child: KitSheetBody(
            children: [
              KitFieldGroup(
                children: [
                  KitFieldColumn(
                    label: 'Garant',
                    child: KitTextField(
                      controller: _guarantor,
                      hint: 'Nom du garant',
                      readOnly: true,
                    ),
                  ),
                  KitFieldPair(
                    leftLabel: 'Plafond de garantie (€)',
                    left: KitTextField(
                      controller: _limit,
                      hint: '4320',
                      readOnly: true,
                    ),
                    rightLabel: 'Fin de garantie',
                    right: KitTextField(
                      controller: _ends,
                      hint: 'JJ/MM/AAAA',
                      readOnly: true,
                    ),
                  ),
                  KitFieldColumn(
                    label: 'Note interne',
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
