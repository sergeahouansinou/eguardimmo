import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/route_args.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled_facts.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../money_route_names.dart';
import '../banking_route_names.dart';
import '../models/bank_account.dart';
import '../models/bank_enums.dart';
import '../models/bank_statement.dart';
import '../viewmodels/statements_viewmodels.dart';
import '../widgets/banking_common.dart';

class const StatementImportScreen({super.key}) extends StatefulWidget {
  @override
  State<StatementImportScreen> createState() => _StatementImportScreenState();
}

class _StatementImportScreenState() extends State<StatementImportScreen> {
  final _content = TextEditingController();
  String? _error;
  String _lastText = '';

  @override
  void initState() {
    super.initState();
    _content.addListener(() {
      if (_content.text == _lastText) return;
      _lastText = _content.text;
      _changed(_content.text);
    });
  }

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  StatementImportViewModel get _viewModel =>
      context.read<StatementImportViewModel>();

  void _changed(String text) {
    final trimmed = text.trim();
    final extension = _viewModel.format == StatementFormat.csv ? 'csv' : 'xml';
    _viewModel.setFile(
      trimmed.isEmpty
          ? null
          : (
              bytes: Uint8List.fromList(utf8.encode(text)),
              name: 'releve.$extension',
            ),
    );
    setState(() => _error = null);
  }

  Future<void> _preview() async {
    final viewModel = _viewModel;
    if (viewModel.file == null) {
      setState(() => _error = 'Collez le contenu du relevé.');
      return;
    }
    final result = await viewModel.runPreview();
    if (!mounted) return;
    announce(
      context,
      result,
      'Relevé analysé.',
      onRefused: (message) {
        setState(() => _error = message);
      },
    );
  }

  Future<void> _import() async {
    final viewModel = _viewModel;
    final result = await viewModel.runImport();
    if (!mounted) return;
    announce(
      context,
      result,
      'Relevé importé.',
      onRefused: (message) => setState(() => _error = message),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<StatementImportViewModel>();
    final result = viewModel.result;
    return SubPageScaffold(
      title: 'Importer un relevé',
      fallbackRoute: MoneyRoutes.bankAccounts,
      footer: result != null
          ? AppButton(
              label: 'Voir le relevé',
              expanded: true,
              onPressed: () => Navigator.pushReplacementNamed<Object?, Object?>(
                context,
                BankingRoutes.statement,
                arguments: ResourceArgs(result.statement.id),
              ),
            )
          : viewModel.preview == null
          ? AppButton(
              label: 'Analyser le relevé',
              expanded: true,
              loading: viewModel.busy,
              onPressed: _preview,
            )
          : AppButton(
              label: 'Importer le relevé',
              expanded: true,
              loading: viewModel.busy,
              onPressed: _import,
            ),
      body: AsyncBody<BankAccount>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, account) => ListView(
          padding: const EdgeInsets.all(AppSpacing.screenGutter),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                Text(
                  account.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (result != null)
                  _Done(result: result)
                else ...[
                  ..._form(viewModel, account),
                  if (_error case final message?)
                    InlineMessage(message: message),
                  if (viewModel.preview case final preview?)
                    _Preview(preview: preview),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _form(
    StatementImportViewModel viewModel,
    BankAccount account,
  ) => [
    ChoiceWrap(
      children: [
        for (final format in StatementFormat.values)
          AppChoiceChip(
            label: format.label,
            selected: viewModel.format == format,
            onSelected: () {
              viewModel.setFormat(format);
              _changed(_content.text);
            },
          ),
      ],
    ),
    if (viewModel.format == StatementFormat.csv && account.csvProfile == null)
      const InlineMessage(
        message:
            'Ce compte n’a pas de profil de lecture CSV : modifiez le compte '
            'pour décrire les colonnes avant d’importer un CSV.',
        tone: PillTone.warning,
      ),
    AppTextField(
      label: 'Contenu du relevé',
      placeholder: viewModel.format == StatementFormat.csv
          ? 'Date;Libellé;Montant\n02/11/2026;VIR LOYER;1060,00'
          : '<?xml version="1.0" encoding="UTF-8"?>…',
      controller: _content,
      maxLines: 8,
      keyboardType: TextInputType.multiline,
    ),
    Text(
      'Ouvrez le fichier reçu de votre banque, copiez son contenu puis '
      'collez-le ici. Les doublons déjà importés sont ignorés.',
      style: Theme.of(context).textTheme.bodySmall,
    ),
  ];
}

class const _Preview({required final StatementPreview preview})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: [
      RuledFacts(
        children: [
          KeyValueRow(
            label: 'Période',
            value:
                'Du ${dayText(preview.periodFrom)} au ${dayText(preview.periodTo)}',
          ),
          KeyValueRow(
            label: 'Lignes dans le fichier',
            value: '${preview.linesTotal}',
          ),
          KeyValueRow(
            label: 'Lignes à importer',
            value: '${preview.wouldImport}',
            emphasized: true,
          ),
          KeyValueRow(label: 'Doublons', value: '${preview.wouldDuplicate}'),
          KeyValueRow(
            label: 'Déjà importées',
            value: '${preview.alreadyImported}',
          ),
          KeyValueRow(
            label: 'Lignes refusées',
            value: '${preview.rejected.length}',
            tone: preview.rejected.isEmpty ? null : PillTone.danger,
          ),
        ],
      ),
      if (preview.rejected.isNotEmpty)
        InlineMessage(
          message:
              'Lignes refusées : ${[for (final line in preview.rejected.take(10)) 'ligne ${line.line} (${line.code})'].join(', ')}.',
          tone: PillTone.warning,
        ),
      for (final line in preview.lines.take(10))
        KeyValueRow(
          label: '${dayText(line.bookingDate)} · ${line.label}',
          value: line.amount.text,
        ),
    ],
  );
}

class const _Done({required final StatementImport result})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: [
      const InlineMessage(message: 'Relevé importé.', tone: PillTone.success),
      RuledFacts(
        children: [
          KeyValueRow(
            label: 'Lignes importées',
            value: '${result.statement.linesImported}',
          ),
          KeyValueRow(
            label: 'Doublons ignorés',
            value: '${result.statement.linesDuplicated}',
          ),
          KeyValueRow(
            label: 'Lignes refusées',
            value: '${result.rejected.length}',
          ),
        ],
      ),
    ],
  );
}
