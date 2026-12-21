import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/organization_snapshot.dart';
import '../viewmodels/organization_viewmodel.dart';
import '../widgets/general_section.dart';
import '../widgets/legal_identity_section.dart';
import '../widgets/logo_section.dart';
import '../widgets/organization_header.dart';
import '../widgets/security_section.dart';

class const OrganizationScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<OrganizationViewModel>();
    return SubPageScaffold(
      title: 'Informations de l’agence',
      fallbackRoute: RouteName.agencyMenu,
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<OrganizationSnapshot>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, snapshot) => _Body(snapshot: snapshot),
        ),
      ),
    );
  }
}

class const _Body({required final OrganizationSnapshot snapshot})
    extends StatefulWidget {
  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState() extends State<_Body> {
  String? _failure;

  void _report(String? message) {
    if (mounted) setState(() => _failure = message);
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = widget.snapshot;
    final organization = snapshot.organization;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        OrganizationHeader(organization: organization),
        const SizedBox(height: AppSpacing.xl),
        if (_failure case final message?) ...[
          InlineMessage(message: message),
          const SizedBox(height: AppSpacing.md),
        ],
        if (!snapshot.canEdit) ...[
          const InlineMessage(
            message: 'Seuls les titulaires et les administrateurs peuvent modifier ces informations.',
            tone: PillTone.info,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        GeneralSection(
          organization: organization,
          canEdit: snapshot.canEdit,
          onFailure: _report,
        ),
        const SizedBox(height: AppSpacing.section),
        if (snapshot.canEdit) ...[
          LogoSection(organization: organization, onFailure: _report),
          const SizedBox(height: AppSpacing.section),
        ],
        LegalIdentitySection(
          organization: organization,
          identity: snapshot.legalIdentity,
          canEdit: snapshot.canEdit,
          onFailure: _report,
        ),
        SecuritySection(
          organization: organization,
          canEdit: snapshot.canEdit,
          onFailure: _report,
        ),
      ],
    );
  }
}
