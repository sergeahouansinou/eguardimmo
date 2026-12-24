import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../kit/kit_controls.dart';
import '../../kit/kit_dock.dart';
import '../../kit/kit_fields.dart';
import '../../kit/kit_frame.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../../tenants/models/tenant_form_values.dart';
import '../../tenants/models/tenant_text_parser.dart';
import '../models/lead_enums.dart';
import '../models/lead_form_values.dart';
import '../models/lead_listing_option.dart';
import '../viewmodels/lead_form_viewmodel.dart';
import '../widgets/lead_form_sections.dart';
import '../widgets/lead_icons.dart';
import '../widgets/lead_listing_sheet.dart';

typedef _Snapshot = ({
  String name,
  String email,
  String phone,
  LeadSource source,
  bool more,
});

class const LeadFormScreen({super.key}) extends StatefulWidget {
  @override
  State<LeadFormScreen> createState() => _LeadFormScreenState();
}

class _LeadFormScreenState() extends State<LeadFormScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _slot = TextEditingController();
  final _message = TextEditingController();
  LeadListingOption? _listing;
  LeadSource _source = LeadSource.phone;
  bool _more = false;
  bool _tried = false;
  bool _done = false;
  String? _quickMessage;
  _Snapshot? _snapshot;
  String? _serverNote;
  Map<LeadField, String> _serverErrors = const {};

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _slot.dispose();
    _message.dispose();
    super.dispose();
  }

  LeadFormValues get _values => LeadFormValues(
    listingId: _listing?.id,
    name: _name.text,
    email: _email.text,
    phone: _phone.text,
    source: _source,
    slot: _slot.text,
    message: _message.text,
  );

  Map<LeadField, String> get _errors => {
    if (_tried) ..._values.errors,
    ..._serverErrors,
  };

  void _edited(LeadField? field) => setState(() {
    if (field != null) _serverErrors = {..._serverErrors}..remove(field);
    _serverNote = null;
  });

  Future<void> _pickListing() async {
    final viewModel = context.read<LeadFormViewModel>();
    final chosen = await showLeadListingSheet(
      context,
      viewModel: viewModel,
      selectedId: _listing?.id,
    );
    if (chosen == null || !mounted) return;
    setState(() {
      _listing = chosen;
      _serverErrors = {..._serverErrors}..remove(LeadField.listing);
    });
  }

  Future<void> _submit() async {
    setState(() {
      _tried = true;
      _serverNote = null;
    });
    if (_values.errors.isNotEmpty) return;
    final viewModel = context.read<LeadFormViewModel>();
    final result = await viewModel.submit(_values);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        setState(() => _done = true);
        showKitToast(context, 'Lead créé avec succès');
      case WriteRefused(:final message, :final fieldErrors):
        setState(() {
          _serverErrors = {
            for (final entry in fieldErrors.entries)
              ?LeadFormValues.fieldOf(entry.key): ?entry.value.firstOrNull,
          };
          _serverNote = _serverErrors.isEmpty ? message : null;
        });
        showKitToast(context, message, warning: true);
      case WriteIgnored():
        break;
    }
  }

  void _applyQuick(String message, {required _Snapshot before}) => setState(() {
    _snapshot ??= before;
    _quickMessage = message;
  });

  _Snapshot get _current => (
    name: _name.text,
    email: _email.text,
    phone: _phone.text,
    source: _source,
    more: _more,
  );

  void _undoQuick() {
    final before = _snapshot;
    if (before == null) return;
    setState(() {
      _name.text = before.name;
      _email.text = before.email;
      _phone.text = before.phone;
      _source = before.source;
      _more = before.more;
      _snapshot = null;
      _quickMessage = null;
    });
  }

  void _call() {
    final before = _current;
    _more = true;
    _source = LeadSource.phone;
    _applyQuick(
      'Source « Téléphone » choisie : saisissez le nom et le numéro de l’appelant.',
      before: before,
    );
  }

  Future<void> _paste() async {
    final before = _current;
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
    final parsed = TenantTextParser.parse(
      text,
      const TenantFormValues(),
    ).values;
    final name = '${parsed.firstName} ${parsed.lastName}'.trim();
    final found =
        (name.isEmpty ? 0 : 1) +
        (parsed.email.isEmpty ? 0 : 1) +
        (parsed.phone.isEmpty ? 0 : 1);
    if (found == 0) {
      showKitToast(
        context,
        'Aucune information reconnue dans le texte collé.',
        warning: true,
      );
      return;
    }
    if (name.isNotEmpty) _name.text = name;
    if (parsed.email.isNotEmpty) _email.text = parsed.email;
    if (parsed.phone.isNotEmpty) {
      _phone.text = parsed.phone;
      _more = true;
    }
    _applyQuick(
      found == 1
          ? '1 information trouvée dans le texte collé.'
          : '$found informations trouvées dans le texte collé.',
      before: before,
    );
  }

  void _contacts() => showKitToast(
    context,
    'Le carnet d’adresses n’est pas accessible depuis cette application.',
    warning: true,
  );

  void _leave() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(true);
    } else {
      navigator.pushReplacementNamed(RouteName.agencyLeadsHome);
    }
  }

  Widget _dock(LeadFormViewModel viewModel, Map<LeadField, String> errors) {
    if (_done) {
      return KitDock(primaryLabel: 'Voir les leads', onPrimary: _leave);
    }
    final missing = _values.requiredRemaining;
    return KitDock(
      primaryLabel: 'Créer le lead',
      primaryBusy: viewModel.busy,
      onPrimary: _submit,
      note: errors.isNotEmpty
          ? Semantics(
              liveRegion: true,
              child: Text(
                'Corrigez les champs signalés en rouge.',
                style: KitText.error.copyWith(fontSize: 11, height: 14 / 11),
              ),
            )
          : missing > 0
          ? KitDockCounter(
              count: missing,
              label: missing > 1 ? 'champs requis' : 'champ requis',
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeadFormViewModel>();
    final errors = _errors;
    return KitScreen(
      title: 'Nouveau lead',
      dock: _dock(viewModel, errors),
      body: KitList(
        children: [
          KitQuickFill(
            actions: [
              (LeadIcons.incoming, 'Appel reçu', _call),
              (LeadIcons.paste, 'Coller', _paste),
              (LeadIcons.contacts, 'Contacts', _contacts),
            ],
            message: _quickMessage,
            onUndo: _undoQuick,
          ),
          if (_serverNote != null)
            KitNote(text: _serverNote!, color: KitColors.error),
          const KitSection(title: 'Propriété'),
          KitFieldGroup(
            children: [
              LeadListingField(
                listing: _listing,
                error: errors[LeadField.listing],
                onTap: _pickListing,
              ),
            ],
          ),
          const KitSection(title: 'Informations du prospect'),
          KitFieldGroup(
            children: [
              KitFieldRow(
                label: 'Nom complet',
                required: true,
                error: errors[LeadField.name],
                child: KitTextField(
                  controller: _name,
                  hint: 'Ex. Jean Dupont',
                  semanticLabel: 'Nom complet',
                  invalid: errors.containsKey(LeadField.name),
                  maxLength: LeadFormValues.maxLine,
                  capitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _edited(LeadField.name),
                ),
              ),
              KitFieldRow(
                label: 'E-mail',
                required: true,
                error: errors[LeadField.email],
                child: KitTextField(
                  controller: _email,
                  hint: 'email@exemple.fr',
                  semanticLabel: 'E-mail',
                  invalid: errors.containsKey(LeadField.email),
                  maxLength: LeadFormValues.maxEmail,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _edited(LeadField.email),
                ),
              ),
              if (_more)
                KitFieldRow(
                  label: 'Téléphone',
                  child: KitTextField(
                    controller: _phone,
                    hint: '06 12 34 56 78',
                    semanticLabel: 'Téléphone',
                    maxLength: LeadFormValues.maxPhone,
                    keyboardType: TextInputType.phone,
                    onChanged: (_) => _edited(null),
                  ),
                ),
            ],
          ),
          const KitSection(title: 'Détails'),
          KitFieldGroup(
            children: [
              LeadSourceField(
                selected: _source,
                onSelected: (source) => setState(() => _source = source),
              ),
              LeadSlotField(
                controller: _slot,
                error: errors[LeadField.slot] ?? '',
                onChanged: (_) => _edited(LeadField.slot),
              ),
              if (_more)
                LeadMessageField(
                  controller: _message,
                  onChanged: (_) => _edited(null),
                ),
            ],
          ),
          if (!_more) LeadMoreLink(onTap: () => setState(() => _more = true)),
        ],
      ),
    );
  }
}
