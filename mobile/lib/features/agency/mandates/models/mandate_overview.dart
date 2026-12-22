import '../../../../core/models/money.dart';
import '../../../../core/utils/json_reader.dart';
import 'mandate_documents.dart';
import 'mandate_enums.dart';

enum MandateEventType(final String key, final String label) {
  signed('signed', 'Mandat signé'),
  amended('amended', 'Avenant aux honoraires'),
  unitAdded('unit_added', 'Lot ajouté'),
  unitEnded('unit_ended', 'Fin de couverture d’un lot'),
  noticeGiven('notice_given', 'Préavis donné'),
  end('end', 'Fin du mandat'),
  payoutExecuted('payout_executed', 'Reversement exécuté');

  static MandateEventType parse(String key) =>
      parseKeyed(values, (value) => value.key, key, 'Événement de mandat');
}

class const MandateEvent({
  required final MandateEventType type,
  required final DateTime date,
  required final Money? amount,
  required final String? batchNumber,
}) {
  factory MandateEvent.fromJson(Map<String, Object?> json) => MandateEvent(
    type: MandateEventType.parse(Json.string(json, 'type')),
    date: Json.day(json, 'date'),
    amount: Money.fromJsonOrNull(json, 'amount'),
    batchNumber: Json.stringOrNull(json, 'batch_number'),
  );
}

class const MandateLetting({
  required final String unitId,
  required final String leaseReference,
  required final bool vacant,
  required final List<String> tenants,
  required final Money? rent,
  required final bool inDebt,
}) {
  factory MandateLetting.fromJson(Map<String, Object?> json) {
    final lease = Json.childOrNull(json, 'lease');
    return MandateLetting(
      unitId: Json.string(Json.child(json, 'unit'), 'id'),
      leaseReference: lease == null ? '' : Json.string(lease, 'reference'),
      vacant: lease == null,
      tenants: [
        for (final tenant in Json.list(json['tenants'], 'locataires'))
          Json.string(Json.object(tenant, 'locataire'), 'display_name'),
      ],
      rent: Money.fromJsonOrNull(json, 'rent_total'),
      inDebt: Json.string(json, 'state') == 'debt',
    );
  }
}

/// Noms des pièces et faits datés du mandat, lus dans la vue d'ensemble du
/// module Reporting : les lignes de partage ne portent que l'identifiant du
/// fichier.
class const MandateOverview({
  required final List<MandateEvent> history,
  required final Map<String, String> fileNames,
  required final List<OverviewDocument> documents,
  required final List<MandateLetting> lettings,
  required final Money? payable,
  required final DateTime? nextPayoutOn,
}) {
  factory MandateOverview.fromJson(Map<String, Object?> json) {
    final names = <String, String>{};
    final documents = <OverviewDocument>[];
    for (final entry in Json.list(json['documents'], 'pièces')) {
      final document = OverviewDocument.tryParse(Json.object(entry, 'pièce'));
      if (document == null) continue;
      names[document.fileId] = document.name;
      documents.add(document);
    }
    final payable = Json.childOrNull(Json.child(json, 'mandant'), 'payable');
    return MandateOverview(
      history: [
        for (final event in Json.list(json['history'], 'historique'))
          MandateEvent.fromJson(Json.object(event, 'événement')),
      ],
      fileNames: names,
      documents: documents,
      lettings: [
        for (final letting in Json.list(json['units'], 'lots'))
          MandateLetting.fromJson(Json.object(letting, 'lot')),
      ],
      payable: payable == null ? null : Money.fromJson(payable, 'amount'),
      nextPayoutOn: payable == null || payable['next_payout_on'] == null
          ? null
          : Json.day(payable, 'next_payout_on'),
    );
  }

  MandateLetting? lettingOf(String unitId) {
    for (final letting in lettings) {
      if (letting.unitId == unitId) return letting;
    }
    return null;
  }
}
