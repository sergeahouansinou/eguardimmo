import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/display_list_view.dart';
import '../../../../core/display/list_display_controller.dart';
import '../../../../core/display/list_display_options.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/refresh_failure_banner.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../display/compliance_display_specs.dart';
import '../models/certificate.dart';
import '../models/certificate_state.dart';
import '../models/certificate_subject.dart';
import '../models/compliance_access.dart';
import '../models/compliance_args.dart';
import '../models/compliance_overview.dart';
import '../models/compliance_scope.dart';
import '../viewmodels/compliance_viewmodels.dart';
import '../widgets/certificate_rows.dart';
import '../widgets/compliance_summary_tab.dart';

class const ComplianceScreen({super.key}) extends StatefulWidget {
  @override
  State<ComplianceScreen> createState() => _ComplianceScreenState();
}

class _ComplianceScreenState() extends State<ComplianceScreen> {
  int _tab = 0;
  ListDisplayController<Certificate>? _display;
  Future<Object?> _displayReady = Future<Object?>.value();
  String _typesSignature = '';

  @override
  void dispose() {
    _display?.dispose();
    super.dispose();
  }

  ListDisplayController<Certificate> _controllerFor(ComplianceOverview data) {
    final signature = data.types.map((t) => t.id).join('|');
    final current = _display;
    if (current != null && signature == _typesSignature) return current;
    current?.dispose();
    _typesSignature = signature;
    final created = ListDisplayController<Certificate>(
      certificatesDisplay(data.types),
    );
    _displayReady = created.load();
    return _display = created;
  }

  Future<void> _push(String route, {Object? arguments}) async {
    final viewModel = context.read<ComplianceViewModel>();
    await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
    if (mounted) await viewModel.load();
  }

  void _open(Certificate certificate) => _push(
    RouteName.agencyCertificate,
    arguments: ResourceArgs(certificate.id),
  );

  Future<void> _filterByState(
    ComplianceOverview data,
    CertificateState state,
  ) async {
    final controller = _controllerFor(data);
    await _displayReady;
    controller
      ..clearFilters()
      ..setFilter('etat', state.key);
    if (mounted) setState(() => _tab = 1);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ComplianceViewModel>();
    final access = context.watch<ComplianceAccessViewModel>();
    final organization = context.read<ComplianceScope>().organization;
    final canWrite = access.state.dataOrNull?.write ?? false;
    final count = viewModel.state.dataOrNull?.certificates.length;
    return SubPageScaffold(
      title: 'Conformité',
      fallbackRoute: RouteName.agencyDocumentsHome,
      action: canWrite
          ? AppIconButton(
              icon: Icons.add_rounded,
              tooltip: 'Ajouter',
              onPressed: () => _push(RouteName.agencyCertificateNew),
            )
          : null,
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UnderlineTabs(
            labels: ['Synthèse', count == null ? 'Pièces' : 'Pièces ($count)'],
            selectedIndex: _tab,
            onChanged: (index) => setState(() => _tab = index),
          ),
          _AccessNotice(access: access),
        ],
      ),
      body: AsyncBody<ComplianceOverview>(
        state: viewModel.state,
        onRetry: viewModel.load,
        skeleton: SkeletonKind.list,
        builder: (context, data) => _tab == 0
            ? RefreshIndicator(
                onRefresh: viewModel.load,
                child: ComplianceSummaryTab(
                  overview: data,
                  organization: organization,
                  canWrite: canWrite,
                  onFilterState: (state) => _filterByState(data, state),
                  onOpen: _open,
                  onCreate: (piece) => _push(
                    RouteName.agencyCertificateNew,
                    arguments: NewCertificateArgs(
                      typeId: piece.type.id,
                      subject: CertificateSubject(
                        SubjectKind.organization,
                        organization,
                      ),
                    ),
                  ),
                ),
              )
            : DisplayListView<Certificate>(
                controller: _controllerFor(data),
                state: viewModel.state.map((overview) => overview.certificates),
                onRefresh: viewModel.load,
                emptyMessage: 'Aucune pièce n’est encore suivie.',
                noMatchMessage: 'Aucune pièce ne correspond à ces critères.',
                itemBuilder: (context, item, mode) => switch (mode) {
                  DisplayMode.compact => CertificateCompactRow(
                    certificate: item,
                    onTap: () => _open(item),
                  ),
                  _ => CertificateRow(
                    certificate: item,
                    onTap: () => _open(item),
                  ),
                },
              ),
      ),
    );
  }
}

class const _AccessNotice({required final ComplianceAccessViewModel access})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (access.state) {
    Failed<ComplianceAccess>(:final message)
        when access.state.dataOrNull == null =>
      RefreshFailureBanner(
        message: 'Droits indisponibles : $message',
        onRetry: access.load,
      ),
    _ => const SizedBox.shrink(),
  };
}
