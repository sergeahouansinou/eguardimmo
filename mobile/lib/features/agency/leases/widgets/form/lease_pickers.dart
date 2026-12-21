import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../forms/select_field.dart';
import '../../../shared/lookup_models.dart';
import '../../../shared/lookup_service.dart';
import '../../../shared/remote_picker.dart';
import 'new_contact_sheet.dart';

RemoteSearch<UnitOption> unitSearch(BuildContext context, String organization) {
  final lookup = context.read<LookupService>();
  return (query) async => [
    for (final unit in await lookup.units(organization, q: query))
      SelectOption<UnitOption>(
        value: unit,
        label: unit.title,
        hint: unit.typeLabel,
      ),
  ];
}

RemoteSearch<PartyOption> partySearch(
  BuildContext context,
  String organization,
) {
  final lookup = context.read<LookupService>();
  return (query) async => [
    for (final party in await lookup.parties(organization, q: query))
      SelectOption<PartyOption>(
        value: party,
        label: party.name,
        hint: party.contact,
      ),
  ];
}

Future<PartyOption?> pickParty(
  BuildContext context,
  String organization, {
  required String title,
}) async {
  final lookup = context.read<LookupService>();
  final picked = await showRemotePicker<PartyOption>(
    context,
    title: title,
    search: partySearch(context, organization),
    createLabel: 'Nouveau contact',
    onCreate: (sheetContext) => showNewContactSheet(
      sheetContext,
      lookup: lookup,
      organization: organization,
    ),
  );
  return picked?.value;
}

Future<UnitOption?> pickUnit(
  BuildContext context,
  String organization, {
  required String title,
}) async {
  final picked = await showRemotePicker<UnitOption>(
    context,
    title: title,
    search: unitSearch(context, organization),
  );
  return picked?.value;
}
