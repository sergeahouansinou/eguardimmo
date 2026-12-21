import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/services/app_clock.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../forms/date_field.dart';
import '../../../forms/form_page.dart';
import '../../../forms/number_input.dart';
import '../../../forms/select_field.dart';
import '../../../forms/toggle_field.dart';
import '../../../shared/lookup_models.dart';
import '../../../shared/remote_picker.dart';
import '../../models/lease_action_args.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_enums.dart';
import '../../viewmodels/lease_viewmodel.dart';
import '../form/lease_pickers.dart';
import '../form/lease_text_field.dart';
import 'action_form_state.dart';

DateTime _startOfUse(Lease lease, DateTime today) =>
    today.isBefore(lease.summary.startsOn) ? lease.summary.startsOn : today;

class const AddLeasePartyForm({super.key, required final Lease lease})
    extends StatefulWidget {
  @override
  State<AddLeasePartyForm> createState() => _AddLeasePartyFormState();
}

class _AddLeasePartyFormState()
    extends State<AddLeasePartyForm>
    with ActionFormState<AddLeasePartyForm> {
  PartyOption? _party;
  PartyRole _role = PartyRole.tenant;
  bool _joint = true;
  String? _guaranteed;
  String _limit = '';
  DateTime? _guaranteeEnds;
  late DateTime? _from = _startOfUse(
    widget.lease,
    dayOf(context.read<AppClock>().now()),
  );

  Future<void> _submit() async {
    final party = _party;
    if (party == null) {
      return fail('Choisissez le contact à ajouter.');
    }
    final from = _from;
    if (from == null) {
      return fail('Indiquez la date d’entrée.');
    }
    final body = <String, Object?>{
      'party_id': party.id,
      'role': _role.key,
      'joint_liability': _role == PartyRole.tenant && _joint,
      'valid_from': isoDay(from),
    };
    if (_role == PartyRole.guarantor) {
      final decimals = Formatters.decimalsFor(widget.lease.currency);
      final limit = NumberInput.minor(_limit, decimals: decimals);
      if (_guaranteed == null) {
        return fail('Indiquez le locataire garanti.');
      }
      if (limit == null || limit <= 0) {
        return fail('Indiquez le plafond de la garantie.');
      }
      body['guarantees_party_id'] = _guaranteed;
      body['guarantee_limit_amount'] = limit;
      if (_guaranteeEnds != null) {
        body['guarantee_ends_on'] = isoDay(_guaranteeEnds!);
      }
    }
    final viewModel = context.read<LeaseViewModel>();
    await send(() => viewModel.addParty(body), 'Partie ajoutée.');
  }

  @override
  Widget build(BuildContext context) {
    final organization = context.read<LeaseViewModel>().organization;
    final tenants = widget.lease.openTenants;
    return FormPage(
      title: LeaseActionKind.addParty.title,
      fallbackRoute: RouteName.agencyLeasesHome,
      submitLabel: 'Ajouter',
      busy: context.watch<LeaseViewModel>().busy,
      error: error,
      onSubmit: _submit,
      children: [
        ChipRow(
          children: [
            for (final role in PartyRole.values)
              AppChoiceChip(
                label: role.label,
                selected: _role == role,
                onSelected: () => setState(() => _role = role),
              ),
          ],
        ),
        RemotePickerField<PartyOption>(
          label: 'Contact',
          placeholder: 'Rechercher un contact',
          valueLabel: _party?.name,
          errorText: fieldError('party_id'),
          search: partySearch(context, organization),
          onChanged: (option) => setState(() => _party = option?.value),
        ),
        DateField(
          label: 'Date d’entrée',
          value: _from,
          errorText: fieldError('valid_from'),
          lastDate: DateTime(2100, 12, 31),
          onChanged: (date) => setState(() => _from = date),
        ),
        if (_role == PartyRole.tenant)
          ToggleField(
            label: 'Solidairement responsable du loyer',
            value: _joint,
            onChanged: (value) => setState(() => _joint = value),
          ),
        if (_role == PartyRole.guarantor) ...[
          SelectField<String>(
            label: 'Locataire garanti',
            options: [
              for (final tenant in tenants)
                SelectOption(value: tenant.party.id, label: tenant.party.label),
            ],
            value: _guaranteed,
            errorText: fieldError('guarantees_party_id'),
            onChanged: (value) => setState(() => _guaranteed = value),
          ),
          LeaseTextField(
            label: 'Plafond de la garantie (${widget.lease.currency})',
            placeholder: '5000',
            initial: _limit,
            keyboardType: decimalKeyboard,
            errorText: fieldError('guarantee_limit_amount'),
            onChanged: (text) => _limit = text,
          ),
          DateField(
            label: 'Fin de la garantie (facultatif)',
            value: _guaranteeEnds,
            clearable: true,
            lastDate: DateTime(2100, 12, 31),
            errorText: fieldError('guarantee_ends_on'),
            onChanged: (date) => setState(() => _guaranteeEnds = date),
          ),
        ],
      ],
    );
  }
}

class const EndLeasePartyForm({
  super.key,
  required final Lease lease,
  required final String lineId,
  final String? noticeRequestId,
}) extends StatefulWidget {
  @override
  State<EndLeasePartyForm> createState() => _EndLeasePartyFormState();
}

class _EndLeasePartyFormState()
    extends State<EndLeasePartyForm>
    with ActionFormState<EndLeasePartyForm> {
  DateTime? _lastDay;

  LeasePartyLine? get _line => widget.lease.parties
      .where((line) => line.id == widget.lineId)
      .firstOrNull;

  Future<void> _submit() async {
    final last = _lastDay;
    if (last == null) {
      return fail('Indiquez le dernier jour de présence.');
    }
    final viewModel = context.read<LeaseViewModel>();
    await send(
      () => viewModel.endParty(
        widget.lineId,
        validTo: nextDay(last),
        noticeRequestId: _line?.role == PartyRole.tenant
            ? widget.noticeRequestId
            : null,
      ),
      'Fin enregistrée.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final line = _line;
    return FormPage(
      title: LeaseActionKind.endParty.title,
      fallbackRoute: RouteName.agencyLeasesHome,
      submitLabel: 'Mettre fin',
      busy: context.watch<LeaseViewModel>().busy,
      error: error,
      onSubmit: _submit,
      children: [
        if (line == null)
          const InlineMessage(
            message: 'Cette partie n’existe plus sur le bail.',
          )
        else ...[
          InlineMessage(
            message: line.role == PartyRole.tenant
                ? '${line.party.label} quitte le bail. Ses garants propres sont clos à la même date. Le dernier locataire ne peut pas partir : résiliez alors le bail.'
                : '${line.party.label} n’est plus rattaché au bail à partir de cette date.',
            tone: PillTone.info,
          ),
          DateField(
            label: 'Dernier jour de présence',
            value: _lastDay,
            lastDate: DateTime(2100, 12, 31),
            errorText: fieldError('valid_to'),
            onChanged: (date) => setState(() => _lastDay = date),
          ),
        ],
      ],
    );
  }
}

class const AddLeaseUnitForm({super.key, required final Lease lease})
    extends StatefulWidget {
  @override
  State<AddLeaseUnitForm> createState() => _AddLeaseUnitFormState();
}

class _AddLeaseUnitFormState()
    extends State<AddLeaseUnitForm>
    with ActionFormState<AddLeaseUnitForm> {
  UnitOption? _unit;
  bool _main = false;
  late DateTime? _from = _startOfUse(
    widget.lease,
    dayOf(context.read<AppClock>().now()),
  );

  Future<void> _submit() async {
    final unit = _unit;
    final from = _from;
    if (unit == null) return fail('Choisissez le lot à ajouter.');
    if (from == null) {
      return fail('Indiquez la date d’entrée du lot.');
    }
    final viewModel = context.read<LeaseViewModel>();
    await send(
      () => viewModel.addUnit(unitId: unit.id, isMain: _main, validFrom: from),
      'Lot ajouté.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final organization = context.read<LeaseViewModel>().organization;
    return FormPage(
      title: LeaseActionKind.addUnit.title,
      fallbackRoute: RouteName.agencyLeasesHome,
      submitLabel: 'Ajouter',
      busy: context.watch<LeaseViewModel>().busy,
      error: error,
      onSubmit: _submit,
      children: [
        RemotePickerField<UnitOption>(
          label: 'Lot',
          placeholder: 'Rechercher un lot',
          valueLabel: _unit?.title,
          errorText: fieldError('unit_id'),
          search: unitSearch(context, organization),
          onChanged: (option) => setState(() => _unit = option?.value),
        ),
        DateField(
          label: 'Date d’entrée du lot',
          value: _from,
          errorText: fieldError('valid_from'),
          lastDate: DateTime(2100, 12, 31),
          onChanged: (date) => setState(() => _from = date),
        ),
        ToggleField(
          label: 'Lot principal',
          hint: 'Un seul lot principal est possible : fermez d’abord l’actuel en le remplaçant.',
          value: _main,
          onChanged: (value) => setState(() => _main = value),
        ),
      ],
    );
  }
}

class const EndLeaseUnitForm({
  super.key,
  required final Lease lease,
  required final String lineId,
}) extends StatefulWidget {
  @override
  State<EndLeaseUnitForm> createState() => _EndLeaseUnitFormState();
}

class _EndLeaseUnitFormState()
    extends State<EndLeaseUnitForm>
    with ActionFormState<EndLeaseUnitForm> {
  DateTime? _lastDay;
  UnitOption? _replacement;

  LeaseUnitLine? get _line =>
      widget.lease.units.where((line) => line.id == widget.lineId).firstOrNull;

  Future<void> _submit() async {
    final last = _lastDay;
    final line = _line;
    if (line == null) {
      return fail('Ce lot n’existe plus sur le bail.');
    }
    if (last == null) {
      return fail('Indiquez le dernier jour d’occupation du lot.');
    }
    if (line.isMain && _replacement == null) {
      return fail('Choisissez le lot qui remplace le lot principal.');
    }
    final viewModel = context.read<LeaseViewModel>();
    await send(
      () => viewModel.endUnit(
        widget.lineId,
        validTo: nextDay(last),
        replaceWithUnitId: line.isMain ? _replacement?.id : null,
      ),
      line.isMain ? 'Lot principal remplacé.' : 'Lot retiré.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final organization = context.read<LeaseViewModel>().organization;
    final line = _line;
    return FormPage(
      title: LeaseActionKind.endUnit.title,
      fallbackRoute: RouteName.agencyLeasesHome,
      submitLabel: line?.isMain ?? false
          ? 'Remplacer le lot'
          : 'Retirer le lot',
      busy: context.watch<LeaseViewModel>().busy,
      error: error,
      onSubmit: _submit,
      children: [
        if (line == null)
          const InlineMessage(message: 'Ce lot n’existe plus sur le bail.')
        else ...[
          InlineMessage(
            message: line.isMain
                ? '${line.unit.label} est le lot principal : désignez le lot qui le remplace.'
                : '${line.unit.label} ne fait plus partie du bail à partir de cette date.',
            tone: PillTone.info,
          ),
          DateField(
            label: 'Dernier jour d’occupation',
            value: _lastDay,
            lastDate: DateTime(2100, 12, 31),
            errorText: fieldError('valid_to'),
            onChanged: (date) => setState(() => _lastDay = date),
          ),
          if (line.isMain)
            RemotePickerField<UnitOption>(
              label: 'Lot de remplacement',
              placeholder: 'Rechercher un lot',
              valueLabel: _replacement?.title,
              errorText: fieldError('replace_with_unit_id'),
              search: unitSearch(context, organization),
              onChanged: (option) =>
                  setState(() => _replacement = option?.value),
            ),
        ],
      ],
    );
  }
}
