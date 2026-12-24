import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/skeleton.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../../sebook/widgets/home/home_toast.dart';
import '../../spaces/formatting/sp_dates.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_layout.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/tenant_intervention.dart';
import '../viewmodels/requests_viewmodel.dart';
import '../widgets/lease_detail_sections.dart';
import '../widgets/request_photos.dart';
import '../widgets/request_presentation.dart';
import '../widgets/request_timeline.dart';
import '../widgets/request_visit_card.dart';
import '../widgets/reschedule_sheet.dart';

/// Écran 196 : « Détail de l’incident ».
class const RequestDetailScreen({super.key, final int initialTab = 0})
    extends StatefulWidget {
  @override
  State<RequestDetailScreen> createState() => _RequestDetailScreenState();
}

class _RequestDetailScreenState() extends State<RequestDetailScreen> {
  final _comment = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send(RequestDetailViewModel viewModel) async {
    if (_comment.text.trim().isEmpty) return;
    final error = await viewModel.comment(_comment.text);
    if (!mounted) return;
    setState(() => _error = error);
    if (error == null) _comment.clear();
  }

  Future<void> _cancel(RequestDetailViewModel viewModel) async {
    final confirmed = await confirmAction(
      context,
      title: 'Annuler cette demande ?',
      message: 'La demande sera classée comme annulée. Vous pourrez en signaler une nouvelle.',
      confirmLabel: 'Annuler la demande',
      keepLabel: 'Conserver',
    );
    if (!confirmed) return;
    final error = await viewModel.cancel();
    if (mounted) setState(() => _error = error);
  }

  Future<void> _confirmVisit(
    RequestDetailViewModel viewModel,
    RequestVisit visit,
  ) async {
    final error = await viewModel.confirmVisit(visit.id);
    if (!mounted) return;
    setState(() => _error = error);
    if (error == null) showHomeToast(context, 'Rendez-vous confirmé');
  }

  Future<void> _reschedule(
    RequestDetailViewModel viewModel,
    RequestVisit visit,
  ) async {
    final choice = await showRescheduleSheet(context, visit: visit);
    if (choice == null || !mounted) return;
    final error = await viewModel.requestReschedule(
      visit.id,
      day: choice.day,
      slot: choice.slot,
    );
    if (!mounted) return;
    setState(() => _error = error);
    if (error == null) showHomeToast(context, 'Demande de report envoyée');
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RequestDetailViewModel>();
    return SpaceDetail(
      title: 'Détail de l’incident',
      body: AsyncBody<TenantIntervention>(
        skeleton: SkeletonKind.detail,
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, r) => SpScroll(
          top: 4,
          gap: 12,
          onRefresh: viewModel.load,
          children: [
            _Header(request: r),
            LeaseBlock(
              title: 'Élément concerné',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KvTable(
                    rows: [
                      if (r.natureLabel case final nature?)
                        KvEntry('Type', nature),
                      KvEntry('Lieu', r.place),
                      if (r.completedOn case final done?)
                        KvEntry('Terminée le', SpDates.full(done)),
                      if (r.declineReason case final reason?)
                        KvEntry('Motif', reason),
                    ],
                  ),
                  const SizedBox(
                    height: 1,
                    child: ColoredBox(color: SpColors.line),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      r.description,
                      style: SpText.row.copyWith(
                        height: 19 / 13,
                        color: HomeColors.text2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            RequestPhotos(request: r),
            if (r.visits.isNotEmpty) ...[
              const SectionHead(title: 'Rendez-vous d’intervention'),
              for (final visit in r.visits)
                RequestVisitCard(
                  visit: visit,
                  busy: viewModel.busy,
                  onConfirm: () => _confirmVisit(viewModel, visit),
                  onReschedule: () => _reschedule(viewModel, visit),
                ),
            ],
            const SectionHead(title: 'Chronologie'),
            RequestTimeline(request: r),
            if (r.state.isOpen)
              _Composer(
                controller: _comment,
                busy: viewModel.busy,
                onSend: () => _send(viewModel),
              ),
            if (_error case final message?)
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    color: HomeColors.error,
                  ),
                ),
              ),
            if (r.cancellable)
              SpTextButton(
                label: 'Annuler la demande',
                danger: true,
                onPressed: viewModel.busy ? null : () => _cancel(viewModel),
              ),
          ],
        ),
      ),
    );
  }
}

class const _Header({required final TenantIntervention request})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final r = request;
    final name = context.select<SessionViewModel, String>(
      (session) => session.user?.name ?? '',
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: Wrap(
                spacing: 10,
                runSpacing: 4,
                children: [
                  if (r.urgency case final urgency?)
                    StatusLine(
                      parts: [StatusPart(urgency.shortLabel, urgency.tone)],
                    ),
                  StatusLine(
                    parts: [StatusPart(r.state.shortLabel, r.state.tone)],
                  ),
                ],
              ),
            ),
            Text(r.reference, style: SpText.tiny),
          ],
        ),
        Text(
          r.title,
          style: SpText.strong.copyWith(fontSize: 15, height: 20 / 15),
        ),
        if (name.isNotEmpty) _Line(SpIcons.person, 'Signalé par $name'),
        _Line(
          SpIcons.calendar,
          'Signalé le ${Formatters.dateLong(r.reportedOn)}',
        ),
      ],
    );
  }
}

class const _Line(final IconData icon, final String text)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    spacing: 6,
    children: [
      Icon(icon, size: 14, color: HomeColors.text2),
      Expanded(child: Text(text, style: SpText.support)),
    ],
  );
}

class const _Composer({
  required final TextEditingController controller,
  required final bool busy,
  required final VoidCallback onSend,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: HomeColors.white,
              border: Border.all(color: HomeColors.control),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Semantics(
              label: 'Ajouter un commentaire',
              textField: true,
              child: TextField(
                controller: controller,
                maxLength: 500,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                style: const TextStyle(fontSize: 15, height: 20 / 15),
                decoration: const InputDecoration(
                  hintText: 'Ajouter un commentaire…',
                  counterText: '',
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),
        ),
        SpIconButton(
          icon: SpIcons.send,
          label: 'Envoyer le commentaire',
          boxed: true,
          onPressed: busy ? null : onSend,
        ),
      ],
    );
  }
}
