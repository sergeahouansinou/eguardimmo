import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../auth/viewmodels/session_viewmodel.dart';
import '../../../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../../org_ui/ag_buttons.dart';
import '../../../org_ui/ag_dock.dart';
import '../../../org_ui/ag_fields.dart';
import '../../../org_ui/ag_overlays.dart';
import '../../../org_ui/ag_page.dart';
import '../../../org_ui/ag_reg.dart';
import '../../../org_ui/ag_style.dart';
import '../../models/agency_kind.dart';
import '../viewmodels/agency_creation_viewmodel.dart';
import '../widgets/ag_warn_note.dart';
import '../widgets/agency_logo_box.dart';
import '../widgets/logo_choice.dart';
import '../widgets/two_up_fields.dart';

/// Planche 163 : création d'une agence ou d'un compte de bailleur individuel.
class const AgencyNewScreen({super.key}) extends StatefulWidget {
  static const nameTooShort = 'Le nom doit contenir au moins 2 caractères.';
  static const firstNameMissing = 'Le prénom est obligatoire.';
  static const lastNameMissing = 'Le nom est obligatoire.';

  @override
  State<AgencyNewScreen> createState() => _AgencyNewScreenState();
}

class _AgencyNewScreenState() extends State<AgencyNewScreen> {
  final _name = TextEditingController();
  late final TextEditingController _first;
  late final TextEditingController _last;
  AgencyKind _kind = AgencyKind.agency;
  AgencyLogo? _logo;
  String? _logoError;
  String? _failure;
  bool _tried = false;
  final Map<String, String> _server = {};

  @override
  void initState() {
    super.initState();
    final full = context.read<SessionViewModel>().user?.name.trim() ?? '';
    final cut = full.indexOf(' ');
    _first = TextEditingController(
      text: cut < 0 ? full : full.substring(0, cut),
    );
    _last = TextEditingController(
      text: cut < 0 ? '' : full.substring(cut + 1).trim(),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  String? _nameError() =>
      _name.text.trim().length < 2 ? AgencyNewScreen.nameTooShort : null;

  String? _firstError() =>
      _first.text.trim().isEmpty ? AgencyNewScreen.firstNameMissing : null;

  String? _lastError() =>
      _last.text.trim().isEmpty ? AgencyNewScreen.lastNameMissing : null;

  String? _shown(String key, String? local) =>
      (_tried ? local : null) ?? _server[key];

  void _edited(String key) => setState(() => _server.remove(key));

  Future<void> _pickLogo() async {
    final choice = await chooseLogo(context);
    if (!mounted) return;
    switch (choice) {
      case LogoPicked(:final bytes, :final mimeType):
        setState(() {
          _logo = (bytes: bytes, mimeType: mimeType);
          _logoError = null;
        });
      case LogoRefused(:final message):
        setState(() => _logoError = message);
      case LogoDismissed():
        break;
    }
  }

  Future<void> _submit() async {
    setState(() {
      _tried = true;
      _failure = null;
    });
    if (_nameError() != null || _firstError() != null || _lastError() != null) {
      return;
    }
    final viewModel = context.read<AgencyCreationViewModel>();
    final profiles = context.read<ProfilesViewModel>();
    final navigator = Navigator.of(context);
    final result = await viewModel.submit(
      kind: _kind,
      name: _name.text.trim(),
      firstName: _first.text.trim(),
      lastName: _last.text.trim(),
      logo: _logo,
    );
    if (!mounted) return;
    switch (result) {
      case AgencyCreated(:final logoFailure):
        unawaited(profiles.load());
        agToast(
          context,
          logoFailure == null
              ? 'Agence créée : vous en êtes le titulaire'
              : 'Agence créée, mais son logo n’a pas été envoyé : $logoFailure',
          warning: logoFailure != null,
        );
        navigator.pop(true);
      case AgencyCreationRefused(:final message, :final fieldErrors):
        setState(() {
          var mapped = false;
          for (final key in const ['name', 'first_name', 'last_name']) {
            final text = fieldErrors[key]?.first;
            if (text == null) continue;
            _server[key] = text;
            mapped = true;
          }
          _failure = mapped ? null : message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AgencyCreationViewModel>().busy;
    return AgPage(
      title: 'Nouvelle agence',
      dock: AgDock(
        primary: AgButton(
          label: 'Créer l’agence',
          busy: busy,
          onPressed: _submit,
        ),
      ),
      children: [
        if (_failure case final message?) AgWarnNote(message: message),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: AgencyLogoBox(bytes: _logo?.bytes, onTap: _pickLogo),
          ),
        ),
        if (_logoError case final message?)
          Text(message, textAlign: TextAlign.center, style: AgText.error),
        AgFieldSet(
          children: [
            AgFieldRow(
              label: 'Type de compte',
              required: true,
              stacked: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 4,
                children: [
                  AgSegments<AgencyKind>(
                    options: [
                      for (final kind in AgencyKind.values) (kind, kind.label),
                    ],
                    selected: _kind,
                    onSelected: (kind) => setState(() => _kind = kind),
                    semanticLabel: 'Type de compte',
                  ),
                  Text(_kind.hint, style: AgText.tiny),
                ],
              ),
            ),
            AgFieldRow(
              label: _kind.nameLabel,
              required: true,
              error: _shown('name', _nameError()),
              child: AgTextInput(
                key: const ValueKey('new-name'),
                controller: _name,
                placeholder: 'ex : SK Real Estate',
                semanticLabel: _kind.nameLabel,
                maxLength: 160,
                invalid: _shown('name', _nameError()) != null,
                capitalization: TextCapitalization.words,
                onChanged: (_) => _edited('name'),
              ),
            ),
            AgFieldRow(
              label: 'Pays',
              required: true,
              child: Semantics(
                label: 'Pays : France, non modifiable',
                excludeSemantics: true,
                child: const Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Text(
                        'France',
                        style: TextStyle(
                          fontSize: 15,
                          height: 20 / 15,
                          color: AgC.text2,
                        ),
                      ),
                    ),
                    Icon(AgIcons.lock, size: 16, color: AgC.muted),
                  ],
                ),
              ),
            ),
            TwoUpFields(
              first: UpField(
                fieldKey: const ValueKey('new-first'),
                label: 'Prénom du titulaire',
                placeholder: 'ex : Awa',
                controller: _first,
                error: _shown('first_name', _firstError()),
                onChanged: (_) => _edited('first_name'),
              ),
              second: UpField(
                fieldKey: const ValueKey('new-last'),
                label: 'Nom du titulaire',
                placeholder: 'ex : Diallo',
                controller: _last,
                error: _shown('last_name', _lastError()),
                onChanged: (_) => _edited('last_name'),
              ),
            ),
          ],
        ),
        const AgNote(
          text: 'Le SIREN et l’adresse du siège se renseignent après la création, dans « Modifier l’agence ». Vous devenez titulaire de l’espace.',
        ),
      ],
    );
  }
}
