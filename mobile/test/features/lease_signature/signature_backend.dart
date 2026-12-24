import 'dart:typed_data';
import 'dart:ui';

import 'package:eguardimmo/core/documents/pdf_renderer.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';

const signatureId = '01a29fd8-b2ff-72e2-b8ea-ebbbefa03fa7';
const documentSha =
    '6ffa7ac711c2310c04607b9fe9f4c1552c57c6bf033ceb3c4bbda02b49be8f9b';
const accountPassword = 'secret-de-test';

final Uint8List pdfBytes = Uint8List.fromList(
  '%PDF-1.7\n%bail à signer'.codeUnits,
);

class FakePdf({final int pages = 2}) extends PdfRenderer {
  var opened = 0;

  @override
  Future<PdfFile> open(Uint8List bytes) async {
    opened++;
    return PdfFile(
      path: '/bail.pdf',
      pageCount: pages,
      pageSizes: List.filled(pages, const Size(595, 842)),
    );
  }

  @override
  Future<Uint8List> renderPage(
    PdfFile pdf,
    int page, {
    required int width,
  }) async => tinyPng;

  @override
  Future<void> close(PdfFile pdf) async {}
}

/// Faux serveur de la signature du bail : réponses réelles capturées sur le
/// backend, preuve d'identité exigée par la signature (comme le middleware
/// `reauthenticated`), pannes programmables.
class SignatureBackend({
  var String detail = 'lease_signature/show_pending',
  var String list = 'lease_signature/list_pending',
  var Object? detailFailure,
  var Object? documentFailure,
  var Object? signFailure,
  var Object? refuseFailure,
}) {
  var proven = false;
  final List<RecordedCall> log = [];

  List<RecordedCall> calls(String method, String path) => [
    for (final call in log)
      if (call.method == method && call.path == path) call,
  ];

  static const base = '/tenant/lease-signatures';

  Object? handle(RecordedCall call) {
    log.add(call);
    switch ((call.method, call.path)) {
      case ('GET', base):
        return apiFixture(list);
      case ('GET', '$base/$signatureId'):
        return detailFailure ?? apiFixture(detail);
      case ('DOWNLOAD', '$base/$signatureId/document'):
        return documentFailure ?? pdfBytes;
      case ('POST', '/auth/reauthentication'):
        final body = call.body;
        if (body is Map<String, Object?> &&
            body['password'] == accountPassword) {
          proven = true;
          return {
            'data': {
              'method': 'password',
              'confirmed_at': '2026-11-15T12:00:00+00:00',
              'expires_at': '2026-11-15T12:10:00+00:00',
            },
          };
        }
        return problem(
          422,
          'reauthentication_invalid',
          'La confirmation est invalide.',
        );
      case ('POST', '$base/$signatureId/signature'):
        if (!proven) {
          return problem(
            403,
            'reauthentication_required',
            'Confirmez votre identité pour continuer.',
          );
        }
        return signFailure ?? apiFixture('lease_signature/signed');
      case ('POST', '$base/$signatureId/refusal'):
        return refuseFailure ?? apiFixture('lease_signature/refused');
    }
    return null;
  }
}

Future<Harness> openSignature(
  WidgetTester tester,
  SignatureBackend backend, {
  Size size = const Size(390, 844),
  double textScale = 1,
  String? id = signatureId,
  FakePdf? pdf,
}) => pumpApp(
  tester,
  handler: backend.handle,
  location: id == null
      ? RouteName.leaseSignature
      : '${RouteName.leaseSignature}/$id',
  size: size,
  textScale: textScale,
  pdfRenderer: pdf ?? FakePdf(),
);
