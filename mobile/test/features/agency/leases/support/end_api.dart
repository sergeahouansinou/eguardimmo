import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:eguardimmo/core/documents/pdf_renderer.dart';

import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fakes.dart';
import 'leases_api.dart';

final endPdf = Uint8List.fromList(utf8.encode('%PDF-1.4\n%%EOF'));

const attestationIdResidence = '01a1ef81-d100-7000-8000-000000000001';
const attestationIdRent = '01a1ef81-d100-7000-8000-000000000002';

class SilentPdfRenderer() extends PdfRenderer {
  int opened = 0;
  int closed = 0;

  @override
  Future<PdfFile> open(Uint8List bytes) async {
    opened++;
    return const PdfFile(
      path: '/fake.pdf',
      pageCount: 1,
      pageSizes: [Size(595, 842)],
    );
  }

  @override
  Future<Uint8List> renderPage(
    PdfFile pdf,
    int page, {
    required int width,
  }) async => tinyPng;

  @override
  Future<void> close(PdfFile pdf) async => closed++;
}

/// Serveur de la fin de bail : les routes de l'écran (solde, états des lieux,
/// attestations) répondent avec des fixtures ; le reste passe au serveur des
/// baux.
class EndApi() extends LeasesApi {
  String endBalance = 'agency/leases/end_balance_owed';
  String inspections = 'agency/leases/end_inspections_none';
  String residenceList = 'agency/leases/attestation_list_empty';
  String rentList = 'agency/leases/attestation_list_empty';
  final List<RecordedCall> attestationCalls = [];
  Object? balanceOverride;
  Completer<void>? leaseGate;

  @override
  Object? call(RecordedCall call) {
    final path = call.path;
    final gate = leaseGate;
    if (gate != null &&
        !gate.isCompleted &&
        call.method == 'GET' &&
        path == leasePath) {
      return gate.future.then((_) => this.call(call));
    }
    if (path == '$base/rent/leases/$leaseId/balance') {
      reads.add(call);
      return balanceOverride ?? apiFixture(endBalance);
    }
    if (path == '$base/reporting/inspections') {
      reads.add(call);
      return apiFixture(inspections);
    }
    final attestations = '$base/reporting/leases/$leaseId/attestations';
    if (path == attestations) {
      attestationCalls.add(call);
      final queued = script['${call.method} ${path.substring(base.length)}'];
      if (queued != null && queued.isNotEmpty) return queued.removeAt(0);
      if (call.method == 'POST') {
        final body = call.body! as Map<String, Object?>;
        return apiFixture(
          body['type'] == 'rent'
              ? 'agency/leases/attestation_rent'
              : 'agency/leases/attestation_residence',
        );
      }
      return apiFixture(
        call.query?['type'] == 'rent' ? rentList : residenceList,
      );
    }
    if (path.startsWith('$base/reporting/attestations/') &&
        path.endsWith('/pdf')) {
      attestationCalls.add(call);
      return endPdf;
    }
    return super.call(call);
  }

  List<RecordedCall> posts() => [
    for (final call in attestationCalls)
      if (call.method == 'POST') call,
  ];
}
