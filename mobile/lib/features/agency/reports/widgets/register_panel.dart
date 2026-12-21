import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/list_display_controller.dart';
import '../../../../core/services/api_client.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../display/register_display_specs.dart';
import '../models/register_contact.dart';
import '../models/register_document.dart';
import '../models/register_insurance.dart';
import '../models/register_notice.dart';
import '../services/register_service.dart';
import '../viewmodels/register_viewmodels.dart';
import 'register_views.dart';

/// Les quatre registres de l'agence (annuaire, assurances, préavis,
/// documents) sans barre d'app : à poser dans une zone de hauteur bornée.
class const RegistersPanel({super.key, required final String organization})
    extends StatefulWidget {
  @override
  State<RegistersPanel> createState() => _RegistersPanelState();
}

class _RegistersPanelState() extends State<RegistersPanel> {
  static const _labels = ['Contacts', 'Assurances', 'Préavis', 'Documents'];
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final organization = widget.organization;
    return MultiProvider(
      key: ValueKey(organization),
      providers: [
        Provider(create: (c) => RegisterService(c.read<ApiClient>())),
        ChangeNotifierProvider(
          create: (c) =>
              RegisterContactsViewModel(c.read<RegisterService>(), organization)
                ..load(),
        ),
        ChangeNotifierProvider(
          create: (c) => RegisterInsurancesViewModel(
            c.read<RegisterService>(),
            organization,
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (c) => RegisterInsuranceSummaryViewModel(
            c.read<RegisterService>(),
            organization,
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (c) =>
              RegisterNoticesViewModel(c.read<RegisterService>(), organization)
                ..load(),
        ),
        ChangeNotifierProvider(
          create: (c) => RegisterDocumentsViewModel(
            c.read<RegisterService>(),
            organization,
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              ListDisplayController<RegisterContact>(contactsDisplay)..load(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              ListDisplayController<RegisterInsurance>(insurancesDisplay)
                ..load(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              ListDisplayController<RegisterNotice>(noticesDisplay)..load(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              ListDisplayController<RegisterDocument>(documentsDisplay)..load(),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UnderlineTabs(
            labels: _labels,
            selectedIndex: _index,
            onChanged: (index) => setState(() => _index = index),
          ),
          Expanded(
            child: switch (_index) {
              0 => const RegisterContactsView(),
              1 => const RegisterInsurancesView(),
              2 => const RegisterNoticesView(),
              _ => const RegisterDocumentsView(),
            },
          ),
        ],
      ),
    );
  }
}
