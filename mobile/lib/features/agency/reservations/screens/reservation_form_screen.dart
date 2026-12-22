import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../kit/kit_controls.dart';
import '../../kit/kit_dock.dart';
import '../../kit/kit_frame.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../../tenants/models/tenant_form_values.dart';
import '../../tenants/models/tenant_text_parser.dart';
import '../display/reservation_format.dart';
import '../models/reservation_form_values.dart';
import '../models/reservation_text_parser.dart';
import '../models/reservation_unit.dart';
import '../viewmodels/reservation_form_viewmodel.dart';
import '../widgets/reservation_form_sections.dart';
import '../widgets/reservation_guests_stepper.dart';
import '../widgets/reservation_icons.dart';
import '../widgets/reservation_quote_card.dart';
import '../widgets/reservation_unit_picker.dart';

typedef _Snapshot = ({
  String firstName,
  String lastName,
  String email,
  String phone,
  String price,
  DateTime? checkIn,
  DateTime? checkOut,
  int guests,
  bool more,
});

class const ReservationFormScreen({super.key}) extends StatefulWidget {
  @override
  State<ReservationFormScreen> createState() => _ReservationFormScreenState();
}

class _ReservationFormScreenState() extends State<ReservationFormScreen> {
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _notes = TextEditingController();
  final _price = TextEditingController();
  String? _unitRef;
  DateTime? _checkIn;
  DateTime? _checkOut;
  int _guests = 2;
  bool _more = false;
  bool _tried = false;
  bool _synced = false;
  String? _quickMessage;
  _Snapshot? _snapshot;
  String? _serverNote;
  Map<ReservationField, String> _serverErrors = const {};
  String? _createdId;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _phone.dispose();
    _notes.dispose();
    _price.dispose();
    super.dispose();
  }

  DateTime get _today =>
      ReservationFormat.dayOf(context.read<AppClock>().now());

  ReservationUnit? _unit(List<ReservationUnit> units) {
    for (final unit in units) {
      if (unit.ref == _unitRef) return unit;
    }
    return units.firstOrNull;
  }

  ReservationFormValues _values(ReservationUnit unit) => ReservationFormValues(
    unit: unit,
    guests: _guests.clamp(1, unit.capacity),
    firstName: _firstName.text,
    lastName: _lastName.text,
    email: _email.text,
    phone: _phone.text,
    notes: _notes.text,
    price: _price.text,
    checkIn: _checkIn,
    checkOut: _checkOut,
  );

  Map<ReservationField, String> _errors(ReservationFormValues values) => {
    if (_tried) ...values.errors(_today),
    ..._serverErrors,
  };

  void _choose(ReservationUnit unit) {
    setState(() {
      _unitRef = unit.ref;
      _price.text = ReservationFormat.priceInput(unit.nightly);
      _guests = _guests.clamp(1, unit.capacity);
      _serverErrors = const {};
      _serverNote = null;
    });
    _requote();
  }

  void _syncFirstUnit(List<ReservationUnit> units) {
    if (_synced || units.isEmpty) return;
    _synced = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _choose(units.first);
    });
  }

  void _edited([ReservationField? field]) {
    setState(() {
      if (field != null) _serverErrors = {..._serverErrors}..remove(field);
      _serverNote = null;
    });
    _requote();
  }

  void _requote() {
    _debounce?.cancel();
    final viewModel = context.read<ReservationFormViewModel>();
    final unit = _unit(viewModel.state.dataOrNull ?? const []);
    if (unit == null) return;
    final draft = _values(unit).quoteDraft(_today);
    _debounce = Timer(
      draft == null ? Duration.zero : const Duration(milliseconds: 350),
      () => viewModel.refreshQuote(draft),
    );
  }

  Future<void> _submit(ReservationUnit unit) async {
    setState(() {
      _tried = true;
      _serverNote = null;
    });
    final draft = _values(unit).draft(_today);
    if (draft == null) return;
    final viewModel = context.read<ReservationFormViewModel>();
    final result = await viewModel.submit(draft);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        setState(() => _createdId = viewModel.created?.id);
        showKitToast(context, 'Réservation créée avec succès');
      case WriteRefused(:final message, :final fieldErrors):
        setState(() {
          _serverErrors = {
            for (final entry in fieldErrors.entries)
              ?ReservationField.fromServer(entry.key): ?entry.value.firstOrNull,
          };
          _serverNote = _serverErrors.isEmpty ? message : null;
        });
        showKitToast(context, message, warning: true);
      case WriteIgnored():
        break;
    }
  }

  _Snapshot get _current => (
    firstName: _firstName.text,
    lastName: _lastName.text,
    email: _email.text,
    phone: _phone.text,
    price: _price.text,
    checkIn: _checkIn,
    checkOut: _checkOut,
    guests: _guests,
    more: _more,
  );

  void _applyQuick(String message, _Snapshot before) {
    setState(() {
      _snapshot ??= before;
      _quickMessage = message;
    });
    _requote();
  }

  void _undoQuick() {
    final before = _snapshot;
    if (before == null) return;
    setState(() {
      _firstName.text = before.firstName;
      _lastName.text = before.lastName;
      _email.text = before.email;
      _phone.text = before.phone;
      _price.text = before.price;
      _checkIn = before.checkIn;
      _checkOut = before.checkOut;
      _guests = before.guests;
      _more = before.more;
      _snapshot = null;
      _quickMessage = null;
    });
    _requote();
  }

  void _lastTraveler(ReservationUnit unit) {
    final viewModel = context.read<ReservationFormViewModel>();
    final traveler = viewModel.lastTraveler;
    if (traveler == null) {
      showKitToast(
        context,
        'Aucun voyageur récent : saisissez les coordonnées du voyageur.',
        warning: true,
      );
      return;
    }
    final before = _current;
    _firstName.text = traveler.firstName;
    _lastName.text = traveler.lastName;
    _email.text = traveler.email;
    if (traveler.phone.isNotEmpty) {
      _phone.text = traveler.phone;
      _more = true;
    }
    _guests = traveler.guests.clamp(1, unit.capacity);
    _applyQuick('Coordonnées de ${traveler.firstName} reprises.', before);
  }

  Future<void> _paste(ReservationUnit unit) async {
    final before = _current;
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final text = clip?.text?.trim() ?? '';
    if (text.isEmpty) {
      showKitToast(
        context,
        'Le presse-papiers est vide : copiez d’abord le message du voyageur.',
        warning: true,
      );
      return;
    }
    final parsed = TenantTextParser.parse(text, const TenantFormValues());
    final hints = ReservationTextParser.parse(text);
    final person = parsed.values;
    final identity =
        (person.firstName.isEmpty && person.lastName.isEmpty ? 0 : 1) +
        (person.email.isEmpty ? 0 : 1) +
        (person.phone.isEmpty ? 0 : 1);
    final found = identity + hints.found;
    if (found == 0) {
      showKitToast(
        context,
        'Aucune information reconnue dans le texte collé.',
        warning: true,
      );
      return;
    }
    if (person.firstName.isNotEmpty) _firstName.text = person.firstName;
    if (person.lastName.isNotEmpty) _lastName.text = person.lastName;
    if (person.email.isNotEmpty) _email.text = person.email;
    if (person.phone.isNotEmpty) {
      _phone.text = person.phone;
      _more = true;
    }
    if (hints.checkIn != null) _checkIn = hints.checkIn;
    if (hints.checkOut != null) _checkOut = hints.checkOut;
    if (hints.guests != null) _guests = hints.guests!.clamp(1, unit.capacity);
    _applyQuick(
      found == 1
          ? '1 information trouvée dans le message collé.'
          : '$found informations trouvées dans le message collé.',
      before,
    );
  }

  void _weekend() {
    final before = _current;
    final (friday, sunday) = ReservationTextParser.weekend(_today);
    _checkIn = friday;
    _checkOut = sunday;
    _applyQuick('Du vendredi au dimanche.', before);
  }

  void _leave() {
    final id = _createdId;
    if (id == null) return;
    Navigator.of(context).pushReplacementNamed(
      RouteName.agencyReservation,
      arguments: ResourceArgs(id),
    );
  }

  Widget? _dock(ReservationFormViewModel viewModel, ReservationUnit? unit) {
    if (unit == null) return null;
    if (_createdId != null) {
      return KitDock(primaryLabel: 'Voir la réservation', onPrimary: _leave);
    }
    final quote = viewModel.quote;
    return KitDock(
      primaryLabel: 'Créer la réservation',
      primaryBusy: viewModel.busy,
      onPrimary: () => _submit(unit),
      note: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Total', style: KitText.tiny),
          Text(
            quote == null || !quote.available ? '—' : quote.total.text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: KitText.body.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReservationFormViewModel>();
    final units = viewModel.state.dataOrNull ?? const <ReservationUnit>[];
    _syncFirstUnit(units);
    final unit = _unit(units);
    return KitScreen(
      title: 'Nouvelle réservation',
      dock: _dock(viewModel, unit),
      body: AsyncBody<List<ReservationUnit>>(
        state: viewModel.state,
        skeleton: SkeletonKind.detail,
        onRetry: viewModel.load,
        builder: (context, all) {
          if (unit == null) {
            return const KitList(
              children: [
                KitEmpty(
                  title: 'Aucun hébergement réservable',
                  message: 'Publiez une annonce de courte durée pour saisir une réservation.',
                  icon: ReservationIcons.empty,
                ),
              ],
            );
          }
          return _form(viewModel, all, unit);
        },
      ),
    );
  }

  Widget _form(
    ReservationFormViewModel viewModel,
    List<ReservationUnit> units,
    ReservationUnit unit,
  ) {
    final values = _values(unit);
    final errors = _errors(values);
    final quote = viewModel.quote;
    final conflict = quote != null && !quote.available
        ? 'Ces dates chevauchent la réservation ${quote.conflictReference ?? ''} '
              'sur cet hébergement.'
        : null;
    final message =
        _serverNote ??
        (_tried ? values.message(_today) : null) ??
        viewModel.quoteError ??
        conflict;
    return KitList(
      children: [
        KitQuickFill(
          actions: [
            (
              ReservationIcons.lastTraveler,
              'Dernier voyageur',
              () => _lastTraveler(unit),
            ),
            (ReservationIcons.paste, 'Coller', () => _paste(unit)),
            (ReservationIcons.calendar, 'Ce week-end', _weekend),
          ],
          message: _quickMessage,
          onUndo: _undoQuick,
        ),
        const KitSection(title: 'Hébergement', rule: false),
        ReservationUnitPicker(
          units: units,
          selectedRef: unit.ref,
          onSelected: _choose,
        ),
        const KitSection(title: 'Voyageur'),
        ReservationTravelerFields(
          firstName: _firstName,
          lastName: _lastName,
          email: _email,
          phone: _phone,
          showPhone: _more,
          errors: errors,
          onChanged: _edited,
        ),
        ReservationGuestsStepper(
          guests: values.guests,
          max: unit.capacity,
          onChanged: (guests) {
            _guests = guests;
            _edited();
          },
        ),
        const KitSection(title: 'Séjour'),
        ReservationStayFields(
          price: _price,
          notes: _notes,
          checkIn: _checkIn,
          checkOut: _checkOut,
          today: _today,
          currency: unit.nightly.currency,
          showNotes: _more,
          errors: errors,
          onCheckIn: (day) {
            _checkIn = day;
            if (_checkOut != null && !_checkOut!.isAfter(day)) _checkOut = null;
            _edited(ReservationField.checkIn);
          },
          onCheckOut: (day) {
            _checkOut = day;
            _edited(ReservationField.checkOut);
          },
          onChanged: _edited,
        ),
        if (message != null)
          Semantics(
            liveRegion: true,
            child: Text(message, style: KitText.error),
          ),
        if (quote != null && quote.available && !viewModel.quoting) ...[
          const KitSection(title: 'Devis'),
          ReservationQuoteCard(quote: quote),
        ],
        if (!_more) _MoreLink(onTap: () => setState(() => _more = true)),
      ],
    );
  }
}

class const _MoreLink({required final VoidCallback onTap})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Ajouter des détails',
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: const Row(
          spacing: 8,
          children: [
            Icon(KitIcons.plusCircle, size: 18, color: KitColors.accentDark),
            Flexible(
              child: Text(
                'Ajouter des détails · 2 champs facultatifs',
                style: KitText.link,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
