import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../sebook/widgets/home/home_toast.dart';
import '../../spaces/formatting/sp_dates.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_dock.dart';
import '../../spaces/widgets/space_layout.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/installment.dart';
import '../services/tenant_rent_service.dart';
import '../viewmodels/installment_detail_viewmodel.dart';
import '../viewmodels/tenant_downloads_viewmodel.dart';
import '../widgets/installment_status.dart';
import '../widgets/lease_detail_sections.dart';
import '../widgets/pdf_pane.dart';

enum InstallmentDocument(final String label) {
  receipt('Quittance'),
  notice('Avis d’échéance'),
}

/// Écran 191 : « Quittance » (ou appel de loyer tant qu'elle n'est pas émise).
class const InstallmentScreen({super.key}) extends StatefulWidget {
  @override
  State<InstallmentScreen> createState() => _InstallmentScreenState();
}

class _InstallmentScreenState() extends State<InstallmentScreen> {
  InstallmentDocument? _picked;

  DocumentRef? _ref(Installment i, InstallmentDocument d) =>
      d == InstallmentDocument.receipt ? i.receipt : i.notice;

  InstallmentDocument? _current(Installment i) {
    final available = [
      for (final d in InstallmentDocument.values)
        if (_ref(i, d) != null) d,
    ];
    if (available.isEmpty) return null;
    return _picked != null && available.contains(_picked)
        ? _picked
        : available.first;
  }

  Future<void> _download(Installment i, InstallmentDocument d) async {
    final downloads = context.read<TenantDownloadsViewModel>();
    final ref = _ref(i, d);
    if (ref == null) return;
    if (d == InstallmentDocument.receipt && ref.id != null) {
      await downloads.receipt(ref.id!, ref.number);
    } else if (d == InstallmentDocument.notice) {
      await downloads.notice(i);
    }
    if (!mounted) return;
    if (downloads.error case final error?) {
      showHomeToast(context, error, warning: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InstallmentDetailViewModel>();
    final downloads = context.watch<TenantDownloadsViewModel>();
    final installment = viewModel.state.dataOrNull;
    final doc = installment == null ? null : _current(installment);
    return SpaceDetail(
      title: 'Quittance',
      dock: installment == null
          ? null
          : SpDock(
              primary: DockAction(
                label: downloads.working ? 'Préparation…' : 'Télécharger',
                icon: SpIcons.download,
                onPressed: doc == null || downloads.working
                    ? null
                    : () => _download(installment, doc),
              ),
              secondary: [
                DockAction(
                  label: 'Paiements',
                  icon: SpIcons.pay,
                  onPressed: () => Navigator.pushNamed<Object?>(
                    context,
                    RouteName.tenantPayments,
                    arguments: ResourceArgs(installment.id),
                  ),
                ),
              ],
            ),
      body: AsyncBody<Installment>(
        skeleton: SkeletonKind.detail,
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, i) {
          final ref = doc == null ? null : _ref(i, doc);
          return SpScroll(
            top: 4,
            bottom: 110,
            gap: 12,
            onRefresh: viewModel.load,
            children: [
              _Header(
                installment: i,
                reference: ref,
                doc: doc,
                onPick: (d) => setState(() => _picked = d),
                available: [
                  for (final d in InstallmentDocument.values)
                    if (_ref(i, d) != null) d,
                ],
              ),
              if (doc != null && ref != null)
                PdfPane(
                  key: ValueKey('${doc.name}:${ref.number}'),
                  fileName: '${ref.number}.pdf',
                  source: 'transmis par ${i.lease.name}',
                  load: () => doc == InstallmentDocument.receipt
                      ? context.read<TenantRentService>().receiptPdf(ref.id!)
                      : context.read<TenantRentService>().noticePdf(i.id),
                )
              else
                const SpEmpty(
                  icon: SpIcons.receipt,
                  title: 'Aucun document émis',
                  message: 'L’avis d’échéance et la quittance apparaîtront ici dès leur émission par l’agence.',
                ),
              LeaseBlock(
                title: 'Informations',
                child: KvTable(
                  rows: [
                    KvEntry('Bail', i.lease.name),
                    KvEntry(
                      'Période',
                      '${SpDates.full(i.periodStart)} – ${SpDates.full(i.periodEnd)}',
                    ),
                    KvEntry('À payer avant le', SpDates.full(i.dueDate)),
                    KvEntry('Total', i.total.text),
                    if (i.isOpen && i.remaining != null)
                      KvEntry(
                        'Reste dû',
                        i.remaining!.text,
                        color: HomeColors.error,
                      ),
                    if (i.notice case final notice?)
                      KvEntry('Avis émis le', SpDates.full(notice.issuedOn)),
                    if (i.receipt case final receipt?)
                      KvEntry(
                        'Quittance émise le',
                        SpDates.full(receipt.issuedOn),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class const _Header({
  required final Installment installment,
  required final DocumentRef? reference,
  required final InstallmentDocument? doc,
  required final List<InstallmentDocument> available,
  required final ValueChanged<InstallmentDocument> onPick,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final i = installment;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                SpDates.monthYear(i.periodStart),
                style: SpText.strong.copyWith(fontSize: 16, height: 22 / 16),
              ),
            ),
            Flexible(
              flex: 2,
              child: StatusLine(parts: [i.statusPart, ?i.latePart]),
            ),
          ],
        ),
        if (reference case final ref?)
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(
                  'N° ${ref.number} · émise le ${SpDates.full(ref.issuedOn)}',
                  style: SpText.support,
                ),
              ),
              SpIconButton(
                icon: SpIcons.copy,
                label: 'Copier le numéro',
                boxed: true,
                size: 15,
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: ref.number));
                  if (context.mounted) showHomeToast(context, 'Numéro copié');
                },
              ),
            ],
          ),
        if (available.length > 1)
          SpSegments<InstallmentDocument>(
            label: 'Document',
            selected: doc ?? available.first,
            onSelected: onPick,
            options: [for (final d in available) (d, d.label)],
          ),
      ],
    );
  }
}
