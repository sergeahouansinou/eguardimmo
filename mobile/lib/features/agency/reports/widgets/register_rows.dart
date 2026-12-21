import 'package:flutter/material.dart';

import '../../../../core/display/list_display_options.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/register_contact.dart';
import '../models/register_document.dart';
import '../models/register_insurance.dart';
import '../models/register_notice.dart';

PillTone insuranceTone(RegisterInsuranceState state) => switch (state) {
  RegisterInsuranceState.conforming => PillTone.success,
  RegisterInsuranceState.expiring => PillTone.warning,
  RegisterInsuranceState.missing => PillTone.danger,
};

PillTone noticeTone(RegisterNoticeState state) => switch (state) {
  RegisterNoticeState.toValidate => PillTone.warning,
  RegisterNoticeState.acknowledged => PillTone.info,
  RegisterNoticeState.inProgress => PillTone.info,
  RegisterNoticeState.done => PillTone.neutral,
};

PillTone scanTone(RegisterScanStatus status) => switch (status) {
  RegisterScanStatus.clean => PillTone.success,
  RegisterScanStatus.pending => PillTone.warning,
  RegisterScanStatus.infected => PillTone.danger,
  RegisterScanStatus.unverifiable => PillTone.warning,
};

String shortDate(DateTime? date) =>
    date == null ? '—' : Formatters.dateLong(date);

Widget contactRow(
  BuildContext context,
  RegisterContact item,
  DisplayMode mode,
  VoidCallback onTap,
) {
  final detail = [
    ?item.profession,
    if (item.categories.isNotEmpty || item.isGuarantor) item.categoriesText,
  ].join(' · ');
  return switch (mode) {
    DisplayMode.compact => CompactRow(
      title: item.displayName,
      subtitle: detail.isEmpty ? item.kind.label : detail,
      onTap: onTap,
    ),
    _ => RegisterRow(
      title: item.displayName,
      subtitle: detail.isEmpty ? item.kind.label : detail,
      status: item.isGuarantor
          ? const StatusPill(label: 'Caution', tone: PillTone.info)
          : null,
      note: item.propertiesText,
      onTap: onTap,
    ),
  };
}

Widget insuranceRow(
  BuildContext context,
  RegisterInsurance item,
  DisplayMode mode,
  VoidCallback onTap,
) {
  final tone = insuranceTone(item.state);
  final place = '${item.propertyName} · lot ${item.unitReference}';
  return switch (mode) {
    DisplayMode.compact => CompactRow(
      title: item.tenantsText,
      subtitle: place,
      trailing: item.state.label,
      trailingColor: tone.color(context.palette),
      onTap: onTap,
    ),
    _ => RegisterRow(
      title: item.tenantsText,
      subtitle: place,
      status: StatusPill(label: item.state.label, tone: tone),
      note: item.endsOn == null
          ? item.insurer
          : 'Jusqu’au ${shortDate(item.endsOn)}',
      onTap: onTap,
    ),
  };
}

Widget noticeRow(
  BuildContext context,
  RegisterNotice item,
  DisplayMode mode,
  VoidCallback onTap,
) {
  final tone = noticeTone(item.state);
  final place = item.unitReference == null
      ? item.leaseReference
      : '${item.propertyName} · lot ${item.unitReference}';
  final departure = item.departureOn == null
      ? null
      : 'Départ le ${shortDate(item.departureOn)}';
  return switch (mode) {
    DisplayMode.compact => CompactRow(
      title: item.tenantsText,
      subtitle: departure ?? place,
      trailing: item.state.label,
      trailingColor: tone.color(context.palette),
      onTap: onTap,
    ),
    _ => RegisterRow(
      title: item.tenantsText,
      subtitle: place,
      status: StatusPill(label: item.state.label, tone: tone),
      note: departure,
      onTap: onTap,
    ),
  };
}

Widget documentRow(
  BuildContext context,
  RegisterDocument item,
  DisplayMode mode,
  VoidCallback onTap,
) {
  final detail = '${item.kind.label} · ${Formatters.fileSize(item.sizeBytes)}';
  return switch (mode) {
    DisplayMode.compact => CompactRow(
      title: item.fileName,
      subtitle: detail,
      trailing: Formatters.dateLong(item.createdAt.toLocal()),
      onTap: onTap,
    ),
    _ => RegisterRow(
      title: item.fileName,
      subtitle: '$detail · ${item.subjectText}',
      status: item.scanStatus == RegisterScanStatus.clean
          ? null
          : StatusPill(
              label: item.scanStatus.label,
              tone: scanTone(item.scanStatus),
            ),
      note: item.sharing == null
          ? Formatters.dateLong(item.createdAt.toLocal())
          : '${item.sharing!.text} · ${Formatters.dateLong(item.createdAt.toLocal())}',
      onTap: onTap,
    ),
  };
}
