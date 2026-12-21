import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/services/api_client.dart';
import 'models/compliance_args.dart';
import 'models/compliance_scope.dart';
import 'services/compliance_service.dart';
import 'services/subject_lookup_service.dart';
import 'viewmodels/certificate_form_seed_viewmodel.dart';
import 'viewmodels/compliance_viewmodels.dart';

/// Services et état partagés par les trois écrans, créés à l'intérieur de la
/// garde du profil. Les lectures d'état sont lancées par chaque écran.
List<SingleChildWidget> complianceServices(String organization) => [
  Provider<ComplianceScope>.value(value: ComplianceScope(organization)),
  ProxyProvider<ApiClient, ComplianceService>(
    update: (_, api, _) => ComplianceService(api),
  ),
  ProxyProvider<ApiClient, SubjectLookupService>(
    update: (_, api, _) => SubjectLookupService(api),
  ),
  ProxyProvider2<ComplianceService, SubjectLookupService, SubjectLabelResolver>(
    update: (_, service, lookup, _) =>
        SubjectLabelResolver(lookup, organization),
  ),
  ChangeNotifierProvider(
    create: (c) =>
        ComplianceAccessViewModel(c.read<ComplianceService>(), organization)
          ..load(),
  ),
];

List<SingleChildWidget> complianceBoardProviders(String organization) => [
  ...complianceServices(organization),
  ChangeNotifierProvider(
    create: (c) =>
        ComplianceViewModel(c.read<ComplianceService>(), organization)..load(),
  ),
];

List<SingleChildWidget> certificateDetailProviders(
  String organization,
  String id,
) => [
  ...complianceServices(organization),
  ChangeNotifierProvider(
    create: (c) => CertificateDetailViewModel(
      c.read<ComplianceService>(),
      organization,
      id,
    )..load(),
  ),
];

List<SingleChildWidget> certificateFormProviders(
  String organization, {
  String? renewingId,
  NewCertificateArgs? preset,
}) => [
  ...complianceServices(organization),
  ChangeNotifierProvider(
    create: (c) => CertificateFormSeedViewModel(
      c.read<ComplianceService>(),
      c.read<SubjectLabelResolver>(),
      organization,
      renewingId: renewingId,
      preset: preset,
    )..load(),
  ),
];
