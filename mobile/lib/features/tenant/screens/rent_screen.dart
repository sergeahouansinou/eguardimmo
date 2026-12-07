import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/widgets/async_list_view.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../../core/widgets/underline_tabs.dart';
import '../models/installment.dart';
import '../models/rent_payment.dart';
import '../viewmodels/installments_viewmodel.dart';
import '../viewmodels/rent_history_viewmodels.dart';
import '../widgets/rent_cards.dart';
import 'documents_screen.dart';

class const RentScreen({super.key}) extends StatefulWidget {
  @override
  State<RentScreen> createState() => _RentScreenState();
}

class _RentScreenState() extends State<RentScreen> {
  static const _tabs = ['Échéances', 'Paiements'];
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(
      title: 'Loyers',
      fallbackRoute: RouteName.tenantHome,
      action: TextButton(
        onPressed: () => Navigator.pushNamed<Object?>(
          context,
          RouteName.tenantDocuments,
          arguments: DocumentsScreen.noticesTab,
        ),
        child: const Text('Avis et quittances'),
      ),
      bottom: UnderlineTabs(
        labels: _tabs,
        selectedIndex: _tab,
        onChanged: (index) => setState(() => _tab = index),
      ),
      body: switch (_tab) {
        0 => const _Installments(),
        _ => const _Payments(),
      },
    );
  }
}

class const _Installments() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InstallmentsViewModel>();
    return AsyncListView<Installment>(
      state: viewModel.state,
      onRefresh: viewModel.load,
      emptyMessage: 'Aucune échéance appelée pour le moment.',
      itemBuilder: (context, installment) => InstallmentCard(
        installment: installment,
        onTap: () => Navigator.pushNamed<Object?>(
          context,
          RouteName.tenantInstallment,
          arguments: ResourceArgs(installment.id),
        ),
      ),
    );
  }
}

class const _Payments() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PaymentsViewModel>();
    return AsyncListView<RentPayment>(
      state: viewModel.state,
      onRefresh: viewModel.load,
      emptyMessage: 'Aucun paiement enregistré pour le moment.',
      itemBuilder: (_, payment) => PaymentCard(payment: payment),
    );
  }
}
