import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/route_args.dart';
import '../../../../../core/services/photo_picker.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../core/widgets/upload_zone.dart';
import '../../models/amount_parser.dart';
import '../../money_route_names.dart';
import '../../widgets/amount_field.dart';
import '../../widgets/date_field.dart';
import '../banking_route_names.dart';
import '../models/bank_account.dart';
import '../viewmodels/reconciliations_viewmodels.dart';
import '../widgets/banking_common.dart';

class const ReconciliationBuildScreen({super.key}) extends StatefulWidget {
  @override
  State<ReconciliationBuildScreen> createState() =>
      _ReconciliationBuildScreenState();
}

class _ReconciliationBuildScreenState()
    extends State<ReconciliationBuildScreen> {
  final _formKey = GlobalKey<FormState>();
  final _balance = TextEditingController();
  String? _accountId;
  DateTime? _month;
  PickedPhoto? _proof;
  String? _error;
  Map<String, List<String>> _fieldErrors = const {};

  @override
  void dispose() {
    _balance.dispose();
    super.dispose();
  }

  String? _field(String key) => _fieldErrors[key]?.firstOrNull;

  Future<void> _pick(PhotoSource source) async {
    final photo = await context.read<PhotoPicker>().pick(source);
    if (photo != null && mounted) setState(() => _proof = photo);
  }

  Future<void> _submit(
    ReconciliationBuildViewModel viewModel,
    List<BankAccount> accounts,
  ) async {
    final accountId = _accountId ?? accounts.firstOrNull?.id;
    final month = _month;
    if (accountId == null || month == null) {
      setState(() => _error = 'Choisissez le compte et le mois à arrêter.');
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    final currency = accounts.firstWhere((a) => a.id == accountId).currency;
    final balance = _balance.text.trim().isEmpty
        ? null
        : AmountParser.parse(_balance.text, currency: currency);
    setState(() {
      _error = null;
      _fieldErrors = const {};
    });
    final result = await viewModel.build(
      accountId: accountId,
      month: '${month.year}-${month.month.toString().padLeft(2, '0')}',
      bankBalance: balance,
      proof: _proof,
    );
    if (!mounted) return;
    if (announce(
      context,
      result,
      'Rapprochement construit.',
      onRefused: (message) => setState(() => _error = message),
    )) {
      final id = viewModel.builtId;
      if (id == null) {
        Navigator.pop(context);
      } else {
        Navigator.pushReplacementNamed<Object?, Object?>(
          context,
          BankingRoutes.reconciliation,
          arguments: ResourceArgs(id),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReconciliationBuildViewModel>();
    final accounts = viewModel.state.dataOrNull ?? const <BankAccount>[];
    return SubPageScaffold(
      title: 'Nouveau rapprochement',
      fallbackRoute: MoneyRoutes.reconciliations,
      footer: accounts.isEmpty
          ? null
          : AppButton(
              label: 'Construire l’état',
              expanded: true,
              loading: viewModel.busy,
              onPressed: () => _submit(viewModel, accounts),
            ),
      body: AsyncBody<List<BankAccount>>(
        state: viewModel.state,
        onRetry: viewModel.load,
        isEmpty: (list) => list.isEmpty,
        emptyMessage: 'Ajoutez un compte bancaire pour construire un état.',
        builder: (context, accounts) => Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.md,
                children: [
                  Text('Compte', style: Theme.of(context).textTheme.labelLarge),
                  ChoiceWrap(
                    children: [
                      for (final account in accounts)
                        AppChoiceChip(
                          label: account.label,
                          selected:
                              (_accountId ?? accounts.first.id) == account.id,
                          onSelected: () =>
                              setState(() => _accountId = account.id),
                        ),
                    ],
                  ),
                  DateField(
                    label: 'Mois à arrêter (n’importe quel jour du mois)',
                    value: _month,
                    errorText: _field('month'),
                    onChanged: (day) => setState(() => _month = day),
                  ),
                  AmountField(
                    controller: _balance,
                    currency: accounts
                        .firstWhere(
                          (a) => a.id == (_accountId ?? accounts.first.id),
                        )
                        .currency,
                    label: 'Solde bancaire de fin de mois',
                    required: false,
                    errorText: _field('bank_balance'),
                  ),
                  Text(
                    'Laissez vide pour utiliser le solde du dernier relevé '
                    'importé. Saisi à la main, il demande une preuve.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  UploadZone(
                    title: _proof == null
                        ? 'Preuve du solde'
                        : 'Preuve : ${_proof!.name}',
                    hint: 'Photo de votre relevé de fin de mois.',
                    actions: [
                      UploadAction(
                        label: 'Prendre une photo',
                        icon: Icons.photo_camera_outlined,
                        onPressed: () => _pick(PhotoSource.camera),
                      ),
                      UploadAction(
                        label: 'Choisir une image',
                        icon: Icons.photo_library_outlined,
                        onPressed: () => _pick(PhotoSource.gallery),
                      ),
                    ],
                    error: _field('proof'),
                  ),
                  if (_error case final message?)
                    InlineMessage(message: message),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
