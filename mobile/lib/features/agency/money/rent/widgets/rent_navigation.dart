import 'package:flutter/material.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../recovery/models/open_case_target.dart';
import '../models/installment.dart';
import '../models/payment_commands.dart';
import '../rent_route_names.dart';
import 'rent_documents.dart';
import 'rent_text.dart';

abstract final class RentNavigation() {
  static Future<Object?> detail(BuildContext context, String installmentId) =>
      Navigator.pushNamed<Object?>(
        context,
        RentRoutes.installment,
        arguments: ResourceArgs(installmentId),
      );

  static Future<Object?> payments(BuildContext context, String installmentId) =>
      Navigator.pushNamed<Object?>(
        context,
        RentRoutes.installmentPayments,
        arguments: ResourceArgs(installmentId),
      );

  static Future<Object?> record(BuildContext context, Installment item) =>
      Navigator.pushNamed<Object?>(
        context,
        RentRoutes.newPayment,
        arguments: PaymentTarget(
          leaseId: item.leaseId,
          context: RentText.period(item.periodStart, item.periodEnd),
          suggested: item.outstanding,
        ),
      );

  static Future<Object?> lease(BuildContext context, String leaseId) =>
      Navigator.pushNamed<Object?>(
        context,
        RouteName.agencyLease,
        arguments: ResourceArgs(leaseId),
      );

  static Future<Object?>? remind(BuildContext context, Installment item) {
    final party = item.partyId;
    if (party == null) return null;
    return Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyRecoveryOpen,
      arguments: ItemArgs(OpenCaseTarget(party, item.leaseId)),
    );
  }

  static VoidCallback? document(
    BuildContext context,
    String organization,
    Installment item,
  ) {
    final receipt = item.receipt;
    if (receipt != null) {
      return () => openReceipt(
        context,
        organization: organization,
        receiptId: receipt.id,
        number: receipt.number,
      );
    }
    final notice = item.notice;
    if (notice != null) {
      return () => openNotice(
        context,
        organization: organization,
        installmentId: item.id,
        number: notice.number,
      );
    }
    return null;
  }
}
