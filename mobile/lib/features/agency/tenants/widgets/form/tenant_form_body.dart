import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/services/app_clock.dart';
import '../../../../../core/services/photo_picker.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../kit/kit_buttons.dart';
import '../../../kit/kit_controls.dart';
import '../../../kit/kit_dock.dart';
import '../../../kit/kit_frame.dart';
import '../../../kit/kit_overlays.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../../models/tenant_form_data.dart';
import '../../models/tenant_form_rules.dart';
import '../../models/tenant_form_values.dart';
import '../../models/tenant_party.dart';
import '../../models/tenant_summary.dart';
import '../../models/tenant_text_parser.dart';
import '../../viewmodels/tenant_form_viewmodel.dart';
import '../tenant_atoms.dart';
import '../tenant_dialog.dart';
import '../tenant_file_sheet.dart';
import '../tenant_icons.dart';
import 'tenant_form_cards.dart';
import 'tenant_form_model.dart';
import 'tenant_form_sections.dart';

class const TenantFormBody({super.key, required final TenantFormData data})
    extends StatefulWidget {
  @override
  State<TenantFormBody> createState() => _TenantFormBodyState();
}

class _TenantFormBodyState() extends State<TenantFormBody> {
  late final TenantFormModel _model = TenantFormModel(
    widget.data.profile == null
        ? widget.data.prefill ?? const TenantFormValues()
        : TenantFormValues.from(widget.data.profile!),
    note: widget.data.profile?.note ?? '',
  );
  Timer? _debounce;
  List<PartySummary> _duplicates = const [];
  String? _serverDuplicate;
  String? _serverError;
  String? _savedId;

  bool get _editing => widget.data.profile != null;

  @override
  void initState() {
    super.initState();
    _model
      ..creation = !_editing
      ..clock = context.read<AppClock>().now
      ..listenToText();
    if (!_editing) {
      _model.firstName.addListener(_scheduleLookup);
      _model.lastName.addListener(_scheduleLookup);
      if (widget.data.prefill != null) _scheduleLookup();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _model.dispose();
    super.dispose();
  }

  void _scheduleLookup() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), _lookup);
  }

  Future<void> _lookup() async {
    final first = _model.firstName.text.trim();
    final last = _model.lastName.text.trim();
    if (_model.kind != PartyKind.person || first.isEmpty || last.isEmpty) {
      _setDuplicates(const []);
      return;
    }
    final viewModel = context.read<TenantFormViewModel>();
    try {
      final found = await viewModel.duplicatesOf(first, last);
      if (mounted && _model.firstName.text.trim() == first) {
        _setDuplicates(found);
      }
    } on Exception {
      if (mounted) _setDuplicates(const []);
    }
  }

  void _setDuplicates(List<PartySummary> found) {
    _model.change(() {
      _duplicates = found;
      _model.duplicateShown = found.isNotEmpty || _serverDuplicate != null;
      if (!_model.duplicateShown) _model.duplicateAccepted = false;
    });
  }

  String get _duplicateText {
    if (_duplicates.isNotEmpty) {
      final party = _duplicates.first;
      final email = party.email == null ? '' : ' (${party.email})';
      return '${party.name}$email existe déjà : même nom et même prénom.';
    }
    return _serverDuplicate ?? '';
  }

  Future<void> _save() async {
    final viewModel = context.read<TenantFormViewModel>();
    setState(() {
      _serverError = null;
    });
    if (!_model.validate()) return;
    final input = _model.values.toInput(_model.savedNote);
    final result = _editing
        ? await viewModel.update(input)
        : await viewModel.create(
            input,
            allowDuplicate: _model.duplicateAccepted,
            invite:
                _model.invite && !_model.values.isCompany ||
                _model.invite && _model.email.text.trim().isNotEmpty,
            scan: _model.values.isCompany ? null : _model.scan,
          );
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        _saved(viewModel);
      case WriteRefused(:final status, :final message, :final fieldErrors):
        if (!_editing && status == 409 && !_model.duplicateAccepted) {
          _serverDuplicate = message;
          _model.change(() => _model.duplicateShown = true);
          _model.validate();
        } else {
          setState(
            () => _serverError =
                fieldErrors.values.firstOrNull?.firstOrNull ?? message,
          );
        }
      case WriteIgnored():
        break;
    }
  }

  void _saved(TenantFormViewModel viewModel) {
    if (_editing) {
      showKitToast(context, 'Modifications enregistrées');
      return;
    }
    final report = viewModel.report!;
    setState(() => _savedId = report.id);
    final failure = report.inviteFailure ?? report.scanFailure;
    if (failure != null) {
      showKitToast(
        context,
        report.inviteFailure != null
            ? 'Locataire ajouté, mais l’invitation n’a pas été envoyée : $failure'
            : 'Locataire ajouté, mais la pièce n’a pas été jointe : $failure',
        warning: true,
      );
    } else {
      showKitToast(
        context,
        report.invited
            ? 'Locataire ajouté, invitation envoyée'
            : 'Locataire ajouté avec succès',
      );
    }
  }

  Future<void> _quick(Future<void> Function() action) async {
    try {
      await action();
    } on PlatformException {
      if (mounted) {
        showKitToast(
          context,
          'Cette action n’est pas autorisée sur cet appareil.',
          warning: true,
        );
      }
    }
  }

  Future<void> _scan() => _quick(() async {
    final photos = context.read<PhotoPicker>();
    final photo = await photos.pick(PhotoSource.camera);
    if (photo == null || !mounted) return;
    _model.apply(
      _model.values,
      message: 'Pièce jointe. Saisissez l’identité puis validez.',
      attach: (bytes: photo.bytes, name: photo.name, mimeType: 'image/jpeg'),
    );
  });

  Future<void> _contacts() async {
    showKitToast(
      context,
      'Le carnet d’adresses n’est pas accessible depuis cette application.',
      warning: true,
    );
  }

  Future<void> _paste() => _quick(() async {
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final text = clip?.text?.trim() ?? '';
    if (text.isEmpty) {
      showKitToast(
        context,
        'Le presse-papiers est vide : copiez d’abord le texte à coller.',
        warning: true,
      );
      return;
    }
    final parsed = TenantTextParser.parse(text, _model.values);
    if (parsed.found == 0) {
      showKitToast(
        context,
        'Aucune information reconnue dans le texte collé.',
        warning: true,
      );
      return;
    }
    if (parsed.values.hasAddress) _model.details = true;
    _model.apply(
      parsed.values,
      message: parsed.found == 1
          ? '1 information trouvée dans le texte collé.'
          : '${parsed.found} informations trouvées dans le texte collé.',
    );
  });

  Future<void> _pickScan() async {
    final file = await pickTenantFile(
      context,
      title: _editing
          ? 'Remplacer la pièce d’identité'
          : 'Ajouter la pièce d’identité',
    );
    if (file == null || !mounted) return;
    if (!_editing) {
      _model.change(() => _model.scan = file);
      return;
    }
    final viewModel = context.read<TenantFormViewModel>();
    final result = await viewModel.replaceIdentity(file);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showKitToast(context, 'Pièce d’identité remplacée');
      case WriteRefused(:final message):
        showKitToast(context, message, warning: true);
      case WriteIgnored():
        break;
    }
  }

  Future<void> _invite() async {
    final email = _model.email.text.trim();
    if (email.isEmpty) {
      showKitToast(
        context,
        'Un e-mail est nécessaire pour inviter',
        warning: true,
      );
      return;
    }
    final result = await context.read<TenantFormViewModel>().invite(email);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showKitToast(context, 'Invitation envoyée à $email');
      case WriteRefused(:final message):
        showKitToast(context, message, warning: true);
      case WriteIgnored():
        break;
    }
  }

  Future<void> _revoke() async {
    final name = _model.values.displayName;
    final confirmed = await showTenantConfirm(
      context,
      title: 'Révoquer l’accès ?',
      message:
          '$name ne pourra plus consulter ses quittances en ligne. La fiche et l’historique sont conservés.',
      confirmLabel: 'Révoquer',
    );
    if (!confirmed || !mounted) return;
    final result = await context.read<TenantFormViewModel>().revoke();
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showKitToast(context, 'Accès révoqué');
      case WriteRefused(:final message):
        showKitToast(context, message, warning: true);
      case WriteIgnored():
        break;
    }
  }

  Future<void> _archive() async {
    final confirmed = await showTenantConfirm(
      context,
      title: 'Archiver la fiche ?',
      message: 'La fiche quitte la liste des locataires ; quittances, paiements et documents restent conservés et la fiche peut être restaurée.',
      confirmLabel: 'Archiver',
    );
    if (!confirmed || !mounted) return;
    final navigator = Navigator.of(context);
    final result = await context.read<TenantFormViewModel>().archive();
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showKitToast(context, 'Fiche archivée');
        navigator.popUntil(
          (route) =>
              route.settings.name == RouteName.agencyTenantsHome ||
              route.isFirst,
        );
      case WriteRefused(:final message):
        showKitToast(context, message, warning: true);
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TenantFormViewModel>();
    return ListenableBuilder(
      listenable: _model,
      builder: (context, _) => KitScreen(
        title: _editing ? 'Modifier le locataire' : 'Nouveau locataire',
        actions: [
          if (!_editing)
            KitIconButton(
              icon: KitIcons.download,
              tooltip: 'Importer depuis un fichier',
              onPressed: () => Navigator.pushNamed<Object?>(
                context,
                RouteName.agencyTenantImport,
              ),
            ),
        ],
        dock: _dock(viewModel),
        body: KitList(
          gap: 10,
          children: _editing ? _editChildren(viewModel) : _createChildren(),
        ),
      ),
    );
  }

  Widget _dock(TenantFormViewModel viewModel) {
    final errors = _model.errors;
    final note = errors.isNotEmpty
        ? Semantics(
            liveRegion: true,
            child: Text(
              'Corrigez les champs signalés en rouge.',
              style: KitText.error.copyWith(fontSize: 11, height: 14 / 11),
            ),
          )
        : null;
    if (_savedId != null) {
      return KitDock(
        primaryLabel: 'Voir la fiche du locataire',
        onPrimary: () => Navigator.pushReplacementNamed<Object?, Object?>(
          context,
          RouteName.agencyTenant,
          arguments: ResourceArgs(_savedId!),
        ),
      );
    }
    final missing = _editing
        ? 0
        : TenantFormRules.requiredRemaining(_model.values);
    return KitDock(
      primaryLabel: _editing ? 'Sauvegarder' : 'Ajouter le locataire',
      primaryBusy: viewModel.busy,
      onPrimary: _save,
      note:
          note ??
          (missing > 0
              ? KitDockCounter(
                  count: missing,
                  label: missing > 1 ? 'champs requis' : 'champ requis',
                )
              : null),
    );
  }

  Widget? get _serverNote => _serverError == null
      ? null
      : KitNote(text: _serverError!, color: KitColors.error);

  List<Widget> _createChildren() {
    final values = _model.values;
    final errors = _model.errors;
    final company = values.isCompany;
    final initials = company
        ? values.companyName.trim().characters.take(2).toString().toUpperCase()
        : [
            values.firstName.trim().characters.take(1).toString(),
            values.lastName.trim().characters.take(1).toString(),
          ].join().toUpperCase();
    return [
      KitQuickFill(
        actions: [
          (TenantIcons.scan, 'Scanner la pièce', _scan),
          (TenantIcons.contacts, 'Contacts', _contacts),
          (TenantIcons.paste, 'Coller un texte', _paste),
        ],
        message: _model.quickMessage,
        onUndo: _model.undoQuickFill,
      ),
      ?_serverNote,
      TenantPreviewCard(
        initials: initials,
        name: values.displayName.isEmpty
            ? 'Nouveau locataire'
            : values.displayName,
        subtitle: company ? 'Société' : 'Particulier',
      ),
      TenantKindSwitch(model: _model),
      TenantIdentitySection(model: _model, editing: false),
      if (!company && _model.duplicateShown)
        TenantDuplicateCard(
          message: _duplicateText,
          accepted: _model.duplicateAccepted,
          onChanged: (value) =>
              _model.change(() => _model.duplicateAccepted = value),
          error: errors[TenantField.duplicate],
        ),
      TenantContactSection(model: _model, editing: false),
      if (!company) ...[
        const KitSection(title: 'Pièce d’identité'),
        TenantSchemeChoice(model: _model),
        if (_model.details) TenantIdNumberField(model: _model),
        TenantFileButton(
          title: _model.scan?.name ?? 'Joindre le scan de la pièce',
          subtitle: _model.scan == null
              ? 'Photo, image ou PDF'
              : 'Taille : ${Formatters.fileSize(_model.scan!.bytes.length)} · appuyer pour remplacer',
          icon: _model.scan == null ? TenantIcons.upload : TenantIcons.fileDone,
          filled: _model.scan != null,
          onTap: _pickScan,
        ),
      ],
      const KitSection(title: 'Accès locataire'),
      TenantInviteCard(
        value: _model.invite,
        onChanged: (value) => _model.change(() => _model.invite = value),
        error: errors[TenantField.invite],
      ),
      if (!_model.details)
        TenantMoreLink(onTap: () => _model.change(() => _model.details = true)),
    ];
  }

  List<Widget> _editChildren(TenantFormViewModel viewModel) {
    final data = viewModel.state.dataOrNull ?? widget.data;
    final values = _model.values;
    final identity = data.identity;
    final initials = [
      values.firstName.trim().characters.take(1).toString(),
      values.lastName.trim().characters.take(1).toString(),
    ].join().toUpperCase();
    final state = data.state;
    return [
      ?_serverNote,
      TenantPreviewCard(
        initials: values.isCompany
            ? values.companyName
                  .trim()
                  .characters
                  .take(2)
                  .toString()
                  .toUpperCase()
            : initials.isEmpty
            ? '?'
            : initials,
        name: values.displayName.isEmpty ? 'Locataire' : values.displayName,
        subtitle: 'Locataire · ${values.isCompany ? 'Société' : 'Particulier'}',
        trailing: switch (state) {
          null || TenantState.noLease => null,
          TenantState.running ||
          TenantState.notice => const TenantBadge(label: 'En location'),
          _ => TenantBadge(label: state.label, color: KitColors.muted),
        },
      ),
      TenantIdentitySection(model: _model, editing: true),
      TenantContactSection(model: _model, editing: true),
      const KitSection(title: 'Pièce d’identité'),
      TenantFileButton(
        title: identity == null
            ? 'Ajouter une pièce d’identité'
            : 'Pièce d’identité enregistrée',
        subtitle: identity == null
            ? 'Photo, image ou PDF'
            : '${identity.file.name} · appuyer pour remplacer',
        icon: identity == null ? TenantIcons.upload : TenantIcons.fileDone,
        filled: identity != null,
        onTap: _pickScan,
      ),
      const KitSection(title: 'Accès à l’espace locataire'),
      if (data.access case final access?)
        TenantAccessCard(access: access, onInvite: _invite, onRevoke: _revoke),
      Center(
        child: KitTextButton(
          label: 'Archiver la fiche',
          icon: TenantIcons.archive,
          color: KitColors.error,
          onPressed: _archive,
        ),
      ),
    ];
  }
}
