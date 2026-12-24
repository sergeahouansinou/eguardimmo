import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/reauth/guarded_write.dart';
import '../../../../../core/widgets/skeleton.dart';
import '../../../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../../../sebook/widgets/home/home_toast.dart';
import '../../../org_ui/ag_buttons.dart';
import '../../../org_ui/ag_dock.dart';
import '../../../org_ui/ag_fields.dart';
import '../../../org_ui/ag_overlays.dart';
import '../../../org_ui/ag_page.dart';
import '../../../org_ui/ag_reg.dart';
import '../../../org_ui/ag_style.dart';
import '../../models/agency_kind.dart';
import '../../models/legal_identity.dart';
import '../../models/organization.dart';
import '../../models/organization_labels.dart';
import '../../models/organization_snapshot.dart';
import '../../viewmodels/organization_viewmodel.dart';
import '../widgets/ag_state_block.dart';
import '../widgets/ag_warn_note.dart';
import '../widgets/edit/agency_edit_draft.dart';
import '../widgets/edit/agency_edit_header.dart';
import '../widgets/edit/agency_edit_spec.dart';
import '../widgets/logo_choice.dart';

/// Planche 164 : identité légale, siège et contact d'une agence.
class const AgencyEditScreen({super.key}) extends StatelessWidget {
  static const readOnlyNotice =
      'Seuls les titulaires et les administrateurs peuvent modifier ces informations.';

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<OrganizationViewModel>();
    final snapshot = viewModel.state.dataOrNull;
    if (snapshot == null) {
      return AgPage(
        title: 'Mon agence',
        children: [
          AgStateBlock<OrganizationSnapshot>(
            state: viewModel.state,
            onRetry: viewModel.load,
            skeleton: SkeletonKind.detail,
          ),
        ],
      );
    }
    return _EditBody(snapshot: snapshot);
  }
}

class const _EditBody({required final OrganizationSnapshot snapshot})
    extends StatefulWidget {
  @override
  State<_EditBody> createState() => _EditBodyState();
}

class _EditBodyState() extends State<_EditBody> {
  late final AgencyEditDraft _draft = AgencyEditDraft.from(
    widget.snapshot.organization,
    widget.snapshot.legalIdentity,
  );
  final Map<EditKey, GlobalKey> _rows = {
    for (final key in EditKey.values) key: GlobalKey(),
  };
  final Map<EditKey, String> _server = {};
  bool _tried = false;
  bool _saving = false;
  String? _failure;
  String? _notice;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Map<EditKey, String> get _errors => {
    if (_tried) ..._draft.errors(),
    ..._server,
  };

  void _focusFirstError(Map<EditKey, String> errors) {
    for (final field in AgencyEditSpec.all) {
      if (!errors.containsKey(field.key)) continue;
      final target = _rows[field.key]?.currentContext;
      if (target != null) {
        unawaited(
          Scrollable.ensureVisible(
            target,
            duration: const Duration(milliseconds: 200),
            alignment: .2,
          ),
        );
      }
      return;
    }
  }

  Future<void> _save() async {
    final viewModel = context.read<OrganizationViewModel>();
    final profiles = context.read<ProfilesViewModel>();
    final snapshot = widget.snapshot;
    setState(() {
      _tried = true;
      _failure = null;
      _notice = null;
      _server.clear();
    });
    final errors = _draft.errors();
    if (errors.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _focusFirstError(errors),
      );
      return;
    }
    final identity = _draft.identity(
      snapshot.organization,
      snapshot.legalIdentity,
    );
    setState(() => _saving = true);
    final outcome = await guardedWrite<LegalIdentity>(
      context,
      () => viewModel.saveLegalIdentity(identity),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    switch (outcome) {
      case GuardedDone():
        unawaited(profiles.load());
        _reportSaved();
      case GuardedRefused(:final message, :final fieldErrors):
        _reportRefused(message, fieldErrors);
      case GuardedCancelled():
        break;
    }
  }

  void _reportSaved() {
    final unsaved = _draft.unsavedLabels();
    if (unsaved.isEmpty) {
      agToast(context, 'Agence modifiée avec succès');
      return;
    }
    final message =
        'Enregistré, sauf : ${unsaved.join(', ')}. Le serveur ne conserve pas encore ces informations.';
    setState(() => _notice = message);
    showHomeToast(
      context,
      message,
      warning: true,
      duration: const Duration(seconds: 6),
    );
  }

  void _reportRefused(String message, Map<String, List<String>> fieldErrors) {
    final byServerKey = {
      for (final field in AgencyEditSpec.all) ?field.serverKey: field.key,
    };
    final mapped = <EditKey, String>{
      for (final MapEntry(:key, :value) in fieldErrors.entries)
        if (byServerKey[key] case final field? when value.isNotEmpty)
          field: value.first,
    };
    setState(() {
      _server.addAll(mapped);
      _failure = mapped.isEmpty ? message : null;
    });
    if (mapped.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _focusFirstError(mapped),
      );
    }
  }

  Future<void> _changeLogo() async {
    final viewModel = context.read<OrganizationViewModel>();
    final profiles = context.read<ProfilesViewModel>();
    final choice = await chooseLogo(context);
    if (!mounted) return;
    switch (choice) {
      case LogoDismissed():
        return;
      case LogoRefused(:final message):
        agToast(context, message, warning: true);
      case LogoPicked(:final bytes, :final mimeType):
        final outcome = await guardedWrite<Organization>(
          context,
          () => viewModel.uploadLogo(bytes, mimeType: mimeType),
        );
        if (!mounted) return;
        switch (outcome) {
          case GuardedDone():
            unawaited(profiles.load());
            agToast(context, 'Logo mis à jour');
          case GuardedRefused(:final message, :final fieldErrors):
            agToast(
              context,
              fieldErrors['file']?.first ?? message,
              warning: true,
            );
          case GuardedCancelled():
            break;
        }
    }
  }

  Widget _row(EditField field, bool editable, Map<EditKey, String> errors) {
    final error = errors[field.key];
    return AgFieldRow(
      key: _rows[field.key],
      label: field.label,
      required: field.required,
      error: error,
      child: AgTextInput(
        key: ValueKey('edit-${field.key.name}'),
        controller: _draft.controller(field.key),
        placeholder: field.placeholder,
        semanticLabel: field.label,
        keyboardType: field.keyboard,
        maxLength: field.maxLength,
        invalid: error != null,
        enabled: editable,
        onChanged: (_) => setState(() => _server.remove(field.key)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = widget.snapshot;
    final organization = snapshot.organization;
    final editable = snapshot.canEdit;
    final errors = _errors;
    final active =
        context.watch<ProfilesViewModel>().active.organization ==
        organization.id;
    final kind = AgencyKind.fromWire(organization.kind);
    return AgPage(
      title: 'Mon agence',
      dock: AgDock(
        primary: AgButton(
          label: 'Sauvegarder',
          busy: _saving,
          onPressed: editable ? _save : null,
        ),
      ),
      children: [
        if (!editable)
          const AgWarnNote(
            message: AgencyEditScreen.readOnlyNotice,
            icon: AgIcons.lock,
          ),
        if (_failure case final message?) AgWarnNote(message: message),
        if (_notice case final message?) AgWarnNote(message: message),
        AgencyEditHeader(
          organization: organization,
          active: active,
          onChangeLogo: editable ? _changeLogo : null,
        ),
        AgCard(
          children: [
            AgKv(
              label: 'Type de compte',
              value: kind?.label ?? organization.kind,
            ),
            AgKv(
              label: 'Pays',
              value: OrganizationLabels.country(organization.country),
            ),
            AgKv(
              label: 'Devise',
              value: OrganizationLabels.currency(organization.currency),
            ),
            const AgNote(
              text: 'Le type de compte et le pays ne se modifient pas.',
              icon: AgIcons.lock,
            ),
          ],
        ),
        for (final section in AgencyEditSpec.sections) ...[
          AgSection(title: section.title, rule: false),
          AgFieldSet(
            children: [
              for (final field in section.fields) _row(field, editable, errors),
            ],
          ),
        ],
      ],
    );
  }
}
