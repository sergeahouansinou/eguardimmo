import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/phone_launcher.dart';
import '../../../../core/services/url_opener.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../kit/kit_controls.dart';
import '../../kit/kit_dock.dart';
import '../../kit/kit_frame.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_sections.dart';
import '../../tenants/models/tenant_form_values.dart';
import '../../visits/models/visit_form_args.dart';
import '../models/agency_lead.dart';
import '../models/lead_enums.dart';
import '../viewmodels/lead_detail_viewmodel.dart';
import '../widgets/lead_detail_cards.dart';
import '../widgets/lead_icons.dart';
import '../widgets/lead_reply_sheet.dart';

class const LeadDetailScreen({super.key}) extends StatefulWidget {
  @override
  State<LeadDetailScreen> createState() => _LeadDetailScreenState();
}

class _LeadDetailScreenState() extends State<LeadDetailScreen> {
  Future<void> _copy(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) showKitToast(context, 'Copié');
  }

  Future<void> _call(String phone) async {
    final opened = await const PhoneLauncher().call(phone);
    if (!opened && mounted) {
      showKitToast(context, 'Impossible de lancer l’appel.', warning: true);
    }
  }

  Future<void> _setStatus(
    LeadDetailViewModel viewModel,
    LeadStatus status,
  ) async {
    final result = await viewModel.setStatus(status);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showKitToast(context, 'Statut mis à jour');
      case WriteRefused(:final message):
        showKitToast(context, message, warning: true);
      case WriteIgnored():
        break;
    }
  }

  Future<void> _reply(AgencyLead lead) async {
    final choice = await showLeadReplySheet(context, lead);
    if (choice == null || !mounted) return;
    switch (choice) {
      case LeadReply.mail:
        final opened = await context.read<UrlOpener>().open(
          Uri(scheme: 'mailto', path: lead.email),
        );
        if (!opened && mounted) {
          showKitToast(
            context,
            'Impossible d’ouvrir l’application de messagerie.',
            warning: true,
          );
        }
      case LeadReply.call:
        await _call(lead.phone!);
      case LeadReply.plan:
        final created = await Navigator.pushNamed<Object?>(
          context,
          RouteName.agencyVisitForm,
          arguments: VisitFormArgs(
            prefill: VisitPrefill(
              leadId: lead.id,
              prospectName: lead.requesterName,
              notes: _notes(lead),
            ),
          ),
        );
        if (created == true && mounted) {
          await context.read<LeadDetailViewModel>().load();
        }
      case LeadReply.openVisit:
        await Navigator.pushNamed<Object?>(
          context,
          RouteName.agencyVisit,
          arguments: ResourceArgs(lead.eventId!),
        );
    }
  }

  static String _notes(AgencyLead lead) {
    final text =
        'Demande reçue sur « ${lead.listing.name} » : créneau souhaité '
        '${lead.requestedSlot}.';
    return text.length <= 1000 ? text : text.substring(0, 1000);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeadDetailViewModel>();
    final lead = viewModel.state.dataOrNull;
    return KitScreen(
      title: 'Détail du lead',
      dock: lead == null
          ? null
          : KitDock(
              primaryLabel: 'Répondre au prospect',
              primaryIcon: LeadIcons.chat,
              onPrimary: () => _reply(lead),
              left: KitDockAction(
                label: 'Créer le locataire',
                icon: LeadIcons.addPerson,
                onPressed: () => Navigator.pushNamed<Object?>(
                  context,
                  RouteName.agencyTenantNew,
                  arguments: TenantFormValues.contact(
                    name: lead.requesterName,
                    email: lead.email,
                    phone: lead.phone,
                  ),
                ),
              ),
            ),
      body: AsyncBody<AgencyLead>(
        state: viewModel.state,
        skeleton: SkeletonKind.detail,
        onRetry: viewModel.load,
        builder: (context, lead) => KitList(
          onRefresh: viewModel.load,
          children: [
            LeadHeaderCard(lead: lead),
            LeadContactCard(lead: lead, onCopy: _copy, onCall: _call),
            LeadVisitCard(slot: lead.requestedSlot),
            LeadMessageCard(message: lead.cleanMessage),
            const KitSection(title: 'Annonce'),
            LeadListingCard(
              listing: lead.listing,
              onTap: () => Navigator.pushNamed<Object?>(
                context,
                RouteName.agencyListingItem,
                arguments: ResourceArgs(lead.listing.id),
              ),
            ),
            const KitSection(title: 'Statut'),
            KitSegments<LeadStatus>(
              label: 'Changer le statut',
              selected: lead.status,
              options: [
                for (final status in LeadStatus.values) (status, status.label),
              ],
              onSelected: (status) => _setStatus(viewModel, status),
            ),
          ],
        ),
      ),
    );
  }
}
