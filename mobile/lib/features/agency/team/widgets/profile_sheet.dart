import 'package:flutter/material.dart';

import '../../../../core/reauth/guarded_write.dart';
import '../../org_ui/ag_buttons.dart';
import '../../org_ui/ag_fields.dart';
import '../../org_ui/ag_overlays.dart';
import '../../org_ui/ag_style.dart';
import '../models/team_commands.dart';
import '../models/team_enums.dart';
import '../models/team_member.dart';
import '../viewmodels/team_viewmodel.dart';

const _nameMax = 60;
const _jobMax = 120;
const _noCivility = '';

/// Feuille « Mon profil dans l'agence » ; renvoie vrai si le profil est
/// enregistré.
Future<bool> showProfileSheet(
  BuildContext context,
  TeamViewModel viewModel,
  TeamMember self,
) async {
  final saved = await showAgSheet<bool>(
    context,
    builder: (_) => _ProfileSheet(viewModel: viewModel, self: self),
  );
  return saved ?? false;
}

class const _ProfileSheet({
  required final TeamViewModel viewModel,
  required final TeamMember self,
}) extends StatefulWidget {
  @override
  State<_ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState() extends State<_ProfileSheet> {
  late final _first = TextEditingController(text: widget.self.firstName);
  late final _last = TextEditingController(text: widget.self.lastName);
  late final _job = TextEditingController(text: widget.self.jobTitle ?? '');
  late String _civility = widget.self.civility?.wire ?? _noCivility;
  bool _tried = false;
  bool _busy = false;
  Map<String, List<String>> _server = const {};
  String? _failure;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _job.dispose();
    super.dispose();
  }

  String? _nameError(String key, TextEditingController controller) {
    final text = controller.text.trim();
    if (_tried && text.isEmpty) return 'Ce champ est obligatoire.';
    if (text.length > _nameMax) return '$_nameMax caractères au maximum.';
    return _server[key]?.first;
  }

  String? get _jobError => _job.text.trim().length > _jobMax
      ? '$_jobMax caractères au maximum.'
      : _server['job_title']?.first;

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _tried = true;
      _server = const {};
      _failure = null;
    });
    if (_nameError('first_name', _first) != null ||
        _nameError('last_name', _last) != null ||
        _jobError != null) {
      return;
    }
    setState(() => _busy = true);
    final job = _job.text.trim();
    final command = ProfileCommand(
      firstName: _first.text.trim(),
      lastName: _last.text.trim(),
      civility: Civility.parse(_civility == _noCivility ? null : _civility),
      jobTitle: job.isEmpty ? null : job,
    );
    final outcome = await guardedWrite<TeamMember>(
      context,
      () => widget.viewModel.updateProfile(command),
    );
    if (!mounted) return;
    switch (outcome) {
      case GuardedDone():
        Navigator.of(context).pop(true);
      case GuardedCancelled():
        setState(() => _busy = false);
      case final GuardedRefused refusal:
        setState(() {
          _busy = false;
          _server = refusal.fieldErrors;
          _failure = refusal.fieldErrors.isEmpty ? refusal.message : null;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AgSheetHeader(title: 'Mon profil dans l’agence'),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                AgFieldSet(
                  children: [
                    AgFieldRow(
                      label: 'Civilité',
                      stacked: true,
                      child: AgSegments<String>(
                        semanticLabel: 'Civilité',
                        selected: _civility,
                        onSelected: (value) =>
                            setState(() => _civility = value),
                        options: [
                          (_noCivility, 'Aucune'),
                          for (final civility in Civility.values)
                            (civility.wire, civility.label),
                        ],
                      ),
                    ),
                    AgFieldRow(
                      label: 'Prénom',
                      required: true,
                      error: _nameError('first_name', _first),
                      child: AgTextInput(
                        controller: _first,
                        placeholder: 'Ex : Awa',
                        semanticLabel: 'Prénom',
                        maxLength: _nameMax,
                        invalid: _nameError('first_name', _first) != null,
                        capitalization: TextCapitalization.words,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    AgFieldRow(
                      label: 'Nom',
                      required: true,
                      error: _nameError('last_name', _last),
                      child: AgTextInput(
                        controller: _last,
                        placeholder: 'Ex : Diallo',
                        semanticLabel: 'Nom',
                        maxLength: _nameMax,
                        invalid: _nameError('last_name', _last) != null,
                        capitalization: TextCapitalization.words,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    AgFieldRow(
                      label: 'Poste',
                      error: _jobError,
                      child: AgTextInput(
                        controller: _job,
                        placeholder: 'Ex : Directrice d’agence',
                        semanticLabel: 'Poste',
                        maxLength: _jobMax,
                        invalid: _jobError != null,
                        capitalization: TextCapitalization.sentences,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                if (_failure case final message?)
                  Text(message, style: AgText.error),
                AgButton(label: 'Enregistrer', busy: _busy, onPressed: _save),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
