import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/reauth/guarded_write.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/services/file_sharer.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../sebook/widgets/home/home_toast.dart';
import '../../spaces/formatting/sp_dates.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_layout.dart';
import '../models/owner_access.dart';
import '../models/owner_document.dart';
import '../models/property_detail.dart';
import '../services/owner_papers_service.dart';
import '../services/owner_service.dart';
import '../viewmodels/owner_access_viewmodel.dart';
import '../viewmodels/owner_property_viewmodel.dart';
import '../viewmodels/property_documents_viewmodel.dart';
import '../viewmodels/property_rents_viewmodel.dart';
import '../widgets/end_mandate_dialog.dart';
import '../widgets/owner_icons.dart';
import '../widgets/paper_empty.dart';
import '../widgets/paper_section_head.dart';
import '../widgets/property_documents.dart';
import '../widgets/property_header.dart';
import '../widgets/property_mandate.dart';
import '../widgets/property_month_card.dart';
import '../widgets/property_rents.dart';
import '../widgets/property_tab_body.dart';

enum _Tab() {
  summary,
  rents,
  documents,
}

/// Écran 200 : fiche d'un bien (résumé, loyers, documents).
class const OwnerPropertyScreen({super.key}) extends StatefulWidget {
  @override
  State<OwnerPropertyScreen> createState() => _OwnerPropertyScreenState();
}

class _OwnerPropertyScreenState() extends State<OwnerPropertyScreen> {
  _Tab _tab = _Tab.summary;
  PropertyRentsViewModel? _rents;
  PropertyDocumentsViewModel? _documents;

  @override
  void dispose() {
    _rents?.dispose();
    _documents?.dispose();
    super.dispose();
  }

  void _select(_Tab tab, PropertyDetail detail, OwnerAccess access) {
    setState(() => _tab = tab);
    if (tab == _Tab.rents && _rents == null) {
      _rents = PropertyRentsViewModel(
        context.read<OwnerService>(),
        access.agencyId,
        detail.mandantName,
        detail.unit.id,
        detail.month,
      )..load();
    }
    final mandate = detail.mandate;
    if (tab == _Tab.documents && _documents == null && mandate != null) {
      _documents = PropertyDocumentsViewModel(
        context.read<OwnerPapersService>(),
        access.agencyId,
        mandate.reference,
        sharer: context.read<FileSharer>(),
      )..load();
    }
  }

  Future<void> _requestEnd(
    OwnerPropertyViewModel viewModel,
    PropertyDetail detail,
  ) async {
    final mandate = detail.mandate;
    if (mandate == null) return;
    final reason = await showEndMandateDialog(
      context,
      reference: mandate.reference,
      unitCount: mandate.units.length,
    );
    if (reason == null || !mounted) return;
    await _write(
      () => viewModel.requestEnd(reason),
      done: 'Demande transmise à l’agence',
    );
  }

  Future<void> _write(
    Future<Object> Function() action, {
    required String done,
  }) async {
    final outcome = await guardedWrite<Object>(context, action, reauth: true);
    if (!mounted) return;
    switch (outcome) {
      case GuardedDone():
        showHomeToast(context, done);
      case GuardedRefused(:final message):
        showHomeToast(context, message, warning: true);
      case GuardedCancelled():
        break;
    }
  }

  Future<void> _download(OwnerDocument document, Rect? origin) async {
    final documents = _documents;
    if (documents == null) return;
    showHomeToast(context, 'Téléchargement lancé');
    final failure = await documents.downloadDocument(document, origin: origin);
    if (failure != null && mounted) {
      showHomeToast(context, failure, warning: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<OwnerPropertyViewModel>();
    final access = context.watch<OwnerAccessViewModel>().selected;
    return SpaceDetail(
      title: 'Bien',
      body: AsyncBody<PropertyDetail>(
        skeleton: SkeletonKind.detail,
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, detail) {
          if (access == null) {
            return const PaperEmpty(
              title: 'Aucun accès propriétaire',
              message:
                  'Aucun accès propriétaire n’est rattaché à votre compte.',
            );
          }
          return SpScroll(
            top: 0,
            gap: 12,
            onRefresh: viewModel.load,
            children: [
              PropertyHeader(detail: detail),
              SpSegments<_Tab>(
                label: 'Contenu de la fiche',
                options: const [
                  (_Tab.summary, 'Résumé'),
                  (_Tab.rents, 'Loyers'),
                  (_Tab.documents, 'Documents'),
                ],
                selected: _tab,
                onSelected: (tab) => _select(tab, detail, access),
              ),
              ..._content(context, viewModel, detail, access),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    OwnerPropertyViewModel viewModel,
    PropertyDetail detail,
    OwnerAccess access,
  ) {
    final mandate = detail.mandate;
    return switch (_tab) {
      _Tab.summary => [
        PaperSectionHead(title: SpDates.monthYear(detail.month)),
        if (detail.rent case final rent? when rent.amounts.called.minor > 0)
          PropertyMonthCard(amounts: rent.amounts, status: detail.rentStatus)
        else
          NoteLine(
            icon: OwnerIcons.note,
            text:
                'Aucun loyer appelé en ${SpDates.monthYear(detail.month).toLowerCase()} pour ce bien.',
          ),
        const PaperSectionHead(title: 'Mandat'),
        if (mandate == null)
          const NoteLine(
            icon: OwnerIcons.note,
            text: 'Aucun mandat ne couvre ce bien actuellement.',
          )
        else
          PropertyMandate(
            mandate: mandate,
            coveredSince:
                mandate.unit(detail.unit.id)?.validFrom ?? mandate.startsOn,
            canRequestEnd:
                mandate.isActive &&
                !access.readOnly &&
                access.role != 'co_owner',
            busy: viewModel.busy,
            onWrite: () =>
                Navigator.pushNamed<Object?>(context, RouteName.agencyMessages),
            onRequestEnd: () => _requestEnd(viewModel, detail),
            onCancelEnd: () =>
                _write(viewModel.cancelEnd, done: 'Demande annulée'),
          ),
      ],
      _Tab.rents => [
        if (_rents case final rents?)
          ListenableBuilder(
            listenable: rents,
            builder: (context, _) => PropertyTabBody(
              state: rents.state,
              onRetry: rents.load,
              builder: (months) => PropertyRents(
                months: months,
                currentMonth: detail.month,
                terms: mandate?.terms,
              ),
            ),
          ),
      ],
      _Tab.documents => [
        if (_documents case final documents?)
          ListenableBuilder(
            listenable: documents,
            builder: (context, _) => PropertyTabBody(
              state: documents.state,
              onRetry: documents.load,
              builder: (items) => PropertyDocuments(
                documents: items,
                isBusy: documents.isBusy,
                onDownload: _download,
              ),
            ),
          )
        else
          const NoteLine(
            icon: OwnerIcons.note,
            text: 'Aucun mandat ne couvre ce bien : aucun document à afficher.',
          ),
      ],
    };
  }
}
