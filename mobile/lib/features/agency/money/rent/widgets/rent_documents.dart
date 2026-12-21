import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../../../core/documents/document_viewer.dart';
import '../services/rent_read_service.dart';

Future<void> openNotice(
  BuildContext context, {
  required String organization,
  required String installmentId,
  required String number,
}) {
  final service = context.read<RentReadService>();
  return showDocumentViewer(
    context,
    title: 'Avis $number',
    fileName: 'avis-$number.pdf',
    load: () => service.file(service.noticePath(organization, installmentId)),
  );
}

Future<void> openReceipt(
  BuildContext context, {
  required String organization,
  required String receiptId,
  required String number,
}) {
  final service = context.read<RentReadService>();
  return showDocumentViewer(
    context,
    title: 'Quittance $number',
    fileName: 'quittance-$number.pdf',
    load: () => service.file(service.receiptPath(organization, receiptId)),
  );
}
