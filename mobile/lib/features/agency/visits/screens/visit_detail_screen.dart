import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/url_opener.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/ruled_facts.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/visit_access.dart';
import '../models/visit_event.dart';
import '../models/visit_form_args.dart';
import '../services/phone_dialer.dart';
import '../viewmodels/visit_viewmodel.dart';
import '../widgets/save_reporting.dart';
import '../widgets/visit_detail_sections.dart';
import '../widgets/visit_report_sheet.dart';

class const VisitDetailScreen({super.key}) extends StatefulWidget {
  @override
  State<VisitDetailScreen> createState() => _VisitDetailScreenState();
}

class _VisitDetailScreenState()
    extends State<VisitDetailScreen>
    with SaveReporting<VisitDetailScreen> {
  Future<void> _confirm(VisitViewModel viewModel) =>
      report(viewModel.confirm, 'Visite confirmée.');

  Future<void> _report(VisitViewModel viewModel, VisitEvent event) async {
    final input = await showVisitReportSheet(
      context,
      outcome: event.status.hasOutcome ? event.status : null,
      text: event.report,
    );
    if (input == null || !mounted) return;
    await report(
      () => viewModel.report(input.outcome, input.text),
      'Compte rendu enregistré.',
    );
  }

  Future<void> _cancel(VisitViewModel viewModel) async {
    final confirmed = await confirmAction(
      context,
      title: 'Annuler cette visite ?',
      message:
          'La visite disparaît de l’agenda. Aucun message n’est envoyé au '
          'prospect : prévenez-le vous-même.',
      confirmLabel: 'Annuler la visite',
      keepLabel: 'Conserver la visite',
    );
    if (!confirmed || !mounted) return;
    await report(viewModel.cancel, 'Visite annulée.');
  }

  Future<void> _edit(VisitViewModel viewModel, VisitDetail detail) async {
    final saved = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyVisitForm,
      arguments: VisitFormArgs(detail: detail),
    );
    if (saved == true && mounted) await viewModel.load();
  }

  Future<void> _call(String phone) async {
    final launched = await const PhoneDialer().dial(phone);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de lancer l’appel.')),
      );
    }
  }

  Future<void> _mail(String address) async {
    final opened = await context.read<UrlOpener>().open(
      Uri(scheme: 'mailto', path: address),
    );
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’ouvrir la messagerie.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<VisitViewModel>();
    final access = context.watch<AgencyAccessViewModel>();
    final canWrite = VisitAccess.canWrite(access.state.dataOrNull);
    final detail = viewModel.state.dataOrNull;
    final event = detail?.event;
    final disabled = viewModel.busy || viewModel.state.isLoading;
    final footer = canWrite && event != null && event.isVisit
        ? _footer(viewModel, event, disabled)
        : null;
    return SubPageScaffold(
      title: 'Visite',
      fallbackRoute: RouteName.agencyVisitsHome,
      footer: footer,
      body: RefreshIndicator(
        onRefresh: () => Future.wait([viewModel.load(), access.load()]),
        child: AsyncBody<VisitDetail>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, detail) {
            final event = detail.event;
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.screenGutter),
              children: [
                VisitHeadline(event: event),
                const SizedBox(height: AppSpacing.lg),
                if (!event.isVisit)
                  const Padding(
                    padding: EdgeInsets.only(bottom: AppSpacing.lg),
                    child: InlineMessage(
                      message: 'Cet événement du planning n’est pas une visite : il ne se gère pas ici.',
                      tone: PillTone.info,
                    ),
                  ),
                if (writeError case final message?) ...[
                  InlineMessage(message: message),
                  const SizedBox(height: AppSpacing.lg),
                ],
                const SectionLabel(title: 'Visite'),
                VisitWhenFacts(event: event),
                const SizedBox(height: AppSpacing.section),
                const SectionLabel(title: 'Prospect'),
                _ProspectFacts(event: event, onCall: _call, onMail: _mail),
                const SizedBox(height: AppSpacing.section),
                const SectionLabel(title: 'Bien et lot'),
                _PlaceFacts(detail: detail),
                if (event.isVisit) ...[
                  const SizedBox(height: AppSpacing.section),
                  const SectionLabel(title: 'Compte rendu'),
                  VisitReportFacts(event: event),
                ],
                if (canWrite && event.canEdit) ...[
                  const SizedBox(height: AppSpacing.section),
                  _Actions(
                    event: event,
                    disabled: disabled,
                    onEdit: () => unawaited(_edit(viewModel, detail)),
                    onReport: () => unawaited(_report(viewModel, event)),
                    onCancel: () => unawaited(_cancel(viewModel)),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget? _footer(VisitViewModel viewModel, VisitEvent event, bool disabled) {
    if (event.isCancelled) return null;
    if (event.canConfirm) {
      return AppButton(
        label: 'Confirmer la visite',
        expanded: true,
        loading: viewModel.busy,
        onPressed: disabled ? null : () => unawaited(_confirm(viewModel)),
      );
    }
    if (!event.status.hasOutcome) {
      return AppButton(
        label: 'Saisir le compte rendu',
        expanded: true,
        onPressed: disabled ? null : () => unawaited(_report(viewModel, event)),
      );
    }
    return null;
  }
}

class const _Actions({
  required final VisitEvent event,
  required final bool disabled,
  required final VoidCallback onEdit,
  required final VoidCallback onReport,
  required final VoidCallback onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ActionRow(
      alignment: WrapAlignment.start,
      children: [
        AppButton(
          label: 'Déplacer ou modifier',
          style: AppButtonStyle.ghost,
          onPressed: disabled ? null : onEdit,
        ),
        if (event.status.hasOutcome || event.canConfirm)
          AppButton(
            label: event.status.hasOutcome
                ? 'Modifier le compte rendu'
                : 'Compte rendu',
            style: AppButtonStyle.ghost,
            onPressed: disabled ? null : onReport,
          ),
        if (event.canCancel)
          AppButton(
            label: 'Annuler la visite',
            style: AppButtonStyle.ghost,
            onPressed: disabled ? null : onCancel,
          ),
      ],
    );
  }
}

class const _ProspectFacts({
  required final VisitEvent event,
  required final Future<void> Function(String phone) onCall,
  required final Future<void> Function(String address) onMail,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final phone = event.prospectPhone;
    final email = event.prospectEmail;
    return RuledFacts(
      children: [
        KeyValueRow(label: 'Nom', value: event.prospectName ?? 'Non renseigné'),
        if (phone == null)
          const KeyValueRow(label: 'Téléphone', value: 'Non renseigné')
        else
          FactWithAction(
            label: 'Téléphone',
            value: phone,
            actionLabel: 'Appeler',
            onAction: () => unawaited(onCall(phone)),
          ),
        if (email == null)
          const KeyValueRow(label: 'E-mail', value: 'Non renseigné')
        else
          FactWithAction(
            label: 'E-mail',
            value: email,
            actionLabel: 'Écrire',
            onAction: () => unawaited(onMail(email)),
          ),
      ],
    );
  }
}

class const _PlaceFacts({required final VisitDetail detail})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final event = detail.event;
    final unitId = event.unitId;
    final propertyId = event.propertyId;
    return RuledFacts(
      children: [
        if (unitId != null)
          FactWithAction(
            label: 'Lot',
            value: detail.place ?? 'Lot associé',
            actionLabel: 'Voir le lot',
            onAction: () => unawaited(
              Navigator.pushNamed<Object?>(
                context,
                RouteName.agencyUnit,
                arguments: ResourceArgs(unitId),
              ),
            ),
          )
        else if (propertyId != null)
          FactWithAction(
            label: 'Bien',
            value: detail.propertyName ?? 'Bien associé',
            actionLabel: 'Voir le bien',
            onAction: () => unawaited(
              Navigator.pushNamed<Object?>(
                context,
                RouteName.agencyProperty,
                arguments: ResourceArgs(propertyId),
              ),
            ),
          )
        else
          const KeyValueRow(label: 'Bien', value: 'Aucun bien associé'),
      ],
    );
  }
}
