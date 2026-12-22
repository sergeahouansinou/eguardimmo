import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../money_route_names.dart';
import '../models/new_installment_data.dart';
import '../viewmodels/new_installment_viewmodel.dart';
import '../widgets/reg/dock_bar.dart';
import '../widgets/reg/reg_controls.dart';
import '../widgets/reg/reg_fields.dart';
import '../widgets/reg/reg_parts.dart';
import '../widgets/reg/reg_sheets.dart';
import '../widgets/reg/reg_style.dart';
import '../widgets/rent_text.dart';

class const NewInstallmentScreen({super.key}) extends StatefulWidget {
  @override
  State<NewInstallmentScreen> createState() => _NewInstallmentScreenState();
}

class _NewInstallmentScreenState() extends State<NewInstallmentScreen> {
  bool _issue = true;
  bool _leaseBad = false;
  String? _formError;

  String _toast(GenerationOutcome outcome) {
    final created = outcome.created;
    final head = created == 0
        ? 'Aucune échéance générée'
        : '$created échéance${created > 1 ? 's' : ''} générée${created > 1 ? 's' : ''}';
    final issued = outcome.issued;
    if (!_issue || issued == 0) return '$head · avis à émettre';
    return '$head · $issued avis émis';
  }

  Future<void> _submit(
    NewInstallmentViewModel viewModel,
    NewInstallmentData data,
  ) async {
    final choice = data.byId(viewModel.leaseId);
    setState(() => _formError = null);
    if (choice == null) {
      setState(() => _leaseBad = true);
      return;
    }
    final result = await viewModel.generate(issue: _issue);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        final outcome = viewModel.outcome;
        if (outcome == null || outcome.nothingToDo) {
          setState(
            () => _formError =
                'Toutes les échéances de ${choice.lease.reference} sont déjà générées : aucune période n’est régénérée.',
          );
          return;
        }
        showRentToast(context, _toast(outcome));
        Navigator.pop(context, true);
      case WriteRefused(:final message):
        setState(() => _formError = message);
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<NewInstallmentViewModel>();
    final data = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: 'Appel de loyer',
      fallbackRoute: MoneyRoutes.installments,
      footer: data == null
          ? null
          : DockBar(
              primary: DockAction(
                label: 'Générer l’appel de loyer',
                icon: RentIcons.generate,
                loading: viewModel.busy,
                onPressed: () => _submit(viewModel, data),
              ),
            ),
      body: AsyncBody<NewInstallmentData>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, data) => _form(viewModel, data),
      ),
    );
  }

  Widget _form(NewInstallmentViewModel viewModel, NewInstallmentData data) {
    final choice = data.byId(viewModel.leaseId);
    return ListView(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 24),
      children: [
        const RegSection(title: 'Bail *'),
        const SizedBox(height: 6),
        if (data.truncated)
          const InlineMessage(
            message: 'Liste partielle : tous les baux ne sont pas affichés.',
          ),
        RegList(
          children: [
            for (final item in data.choices)
              RegOptionRow(
                key: ValueKey(item.lease.id),
                selected: item.lease.id == viewModel.leaseId,
                onPressed: () {
                  setState(() {
                    _leaseBad = false;
                    _formError = null;
                  });
                  viewModel.pick(item.lease.id);
                },
                content: [
                  Text(item.lease.tenantLabel, style: RegText.strong(context)),
                  if (item.lease.unitLabel case final unit?)
                    Text(
                      unit,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: RegText.tertiary(context),
                    ),
                  Text(item.lease.reference, style: RegText.tertiary(context)),
                ],
                trailing: Text(
                  item.latestTotal?.text ?? '—',
                  style: RegText.secondary(context),
                ),
              ),
          ],
        ),
        if (_leaseBad)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: RegError(text: 'Choisissez le bail à facturer.'),
          ),
        if (choice != null) ..._schedule(viewModel, choice),
        const RegSection(title: 'Options'),
        const SizedBox(height: 6),
        RegFieldGroup(
          children: [
            RegSwitchRow(
              title: 'Émettre l’avis d’échéance',
              subtitle:
                  'Numérote et fige le PDF, appelle le loyer au grand livre.',
              value: _issue,
              onChanged: (value) => setState(() => _issue = value),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const _RegularizationNote(),
        if (_formError case final message?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: RegError(text: message),
          ),
      ],
    );
  }

  List<Widget> _schedule(
    NewInstallmentViewModel viewModel,
    BillingChoice choice,
  ) {
    final terms = viewModel.terms;
    final latest = choice.latest;
    return [
      const RegSection(title: 'Échéancier du bail'),
      const SizedBox(height: 6),
      if (viewModel.termsLoading)
        const LinearProgressIndicator(minHeight: 2)
      else if (viewModel.termsError case final message?)
        InlineMessage(message: message)
      else
        RegList(
          children: [
            RegCard(
              children: [
                Kvr(
                  label: 'Périodicité',
                  value:
                      '${choice.lease.periodicityLabel} · ${terms?.timingLabel ?? '—'}',
                ),
                Kvr(
                  label: 'Jour d’échéance',
                  value: terms?.dueDay == null
                      ? '—'
                      : 'le ${terms!.dueDay} du mois',
                ),
                Kvr(
                  label: 'Loyer (hors charges)',
                  value: terms?.rent?.text ?? '—',
                ),
                Kvr(
                  label: 'Provision pour charges',
                  value: terms?.charges?.text ?? '—',
                ),
                const RegRule(),
                TotalLine(label: 'Total', amount: terms?.total?.text ?? '—'),
              ],
            ),
            RegCard(
              children: [
                Text(
                  '${choice.generated} échéance${choice.generated > 1 ? 's' : ''} déjà générée${choice.generated > 1 ? 's' : ''}',
                  style: RegText.strong(context),
                ),
                Text(
                  latest == null
                      ? 'Aucune période générée pour ce bail : les échéances dont l’avis est émissible à ce jour seront créées.'
                      : 'Dernière période : ${RentText.period(latest.periodStart, latest.periodEnd)} (échéance du ${Formatters.dateLong(latest.dueDate)}). Les échéances manquantes dont l’avis est émissible à ce jour seront créées.',
                  style: RegText.secondary(context),
                ),
              ],
            ),
          ],
        ),
    ];
  }
}

class const _RegularizationNote() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Icon(RentIcons.info, size: 14, color: p.textSubtle),
        Expanded(
          child: Text.rich(
            TextSpan(
              text: 'Une période déjà générée, même annulée, n’est jamais régénérée. Les régularisations de charges se créent depuis ',
              children: [
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: InkWell(
                    onTap: () => Navigator.pushNamed<Object?>(
                      context,
                      MoneyRoutes.exercises,
                    ),
                    child: Text(
                      'Régularisation',
                      style: RegText.secondary(context).copyWith(
                        fontWeight: FontWeight.w600,
                        color: RegTone.success.color(p),
                      ),
                    ),
                  ),
                ),
                const TextSpan(text: '.'),
              ],
            ),
            style: RegText.secondary(context),
          ),
        ),
      ],
    );
  }
}
