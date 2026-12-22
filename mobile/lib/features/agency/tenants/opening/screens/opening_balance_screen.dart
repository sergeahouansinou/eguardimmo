import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/route_args.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../kit/kit_buttons.dart';
import '../../../kit/kit_dock.dart';
import '../../../kit/kit_fields.dart';
import '../../../kit/kit_frame.dart';
import '../../../kit/kit_overlays.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../../../money/rent/rent_route_names.dart';
import '../models/opening_form.dart';
import '../models/opening_lease.dart';
import '../viewmodels/opening_balance_viewmodel.dart';
import '../widgets/opening_fields.dart';
import '../widgets/opening_icons.dart';
import '../widgets/opening_lease_card.dart';

class const OpeningBalanceScreen({super.key}) extends StatefulWidget {
  @override
  State<OpeningBalanceScreen> createState() => _OpeningBalanceScreenState();
}

class _OpeningBalanceScreenState() extends State<OpeningBalanceScreen> {
  final _total = TextEditingController();
  final _paid = TextEditingController();
  final _date = TextEditingController();
  final _source = TextEditingController();
  final _note = TextEditingController();
  bool _seeded = false;

  @override
  void dispose() {
    for (final controller in [_total, _paid, _date, _source, _note]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save(OpeningBalanceViewModel model) async {
    final result = await model.save();
    if (!mounted) return;
    if (result is WriteDone && model.saved) {
      showKitToast(context, 'Solde d’ouverture enregistré');
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<OpeningBalanceViewModel>();
    final lease = model.state.dataOrNull;
    if (lease != null && !_seeded) {
      _seeded = true;
      _date.text = model.form(lease).date;
    }
    return KitScreen(
      title: 'Solde d’ouverture',
      dock: lease == null ? null : _dock(context, model, lease),
      body: AsyncBody<OpeningLease>(
        state: model.state,
        onRetry: model.load,
        builder: (context, lease) => _body(model, lease),
      ),
    );
  }

  Widget _body(OpeningBalanceViewModel model, OpeningLease lease) {
    final form = model.form(lease);
    final errors = model.errors;
    final locked = model.locked;
    final decimals = Formatters.decimalsFor(lease.currency);
    final symbol = _symbol(lease.currency);
    return KitList(
      children: [
        const KitSection(title: 'Bail concerné'),
        OpeningLeaseCard(lease: lease),
        const KitNote(
          icon: OpeningIcons.info,
          text: 'Reprenez ici ce que le locataire devait déjà avant l’arrivée du bail dans eGuardImmo (ancien logiciel, cahier). Une seule reprise par bail.',
        ),
        if (model.exists || model.saved)
          const OpeningBanner(
            text: 'Un solde d’ouverture existe déjà pour ce bail.',
          ),
        const KitSection(title: 'Montants'),
        KitCard(
          gap: 10,
          children: [
            KitFieldGroup(
              children: [
                KitFieldRow(
                  label: 'Total dû ($symbol)',
                  required: true,
                  error: errors[OpeningField.total],
                  child: KitTextField(
                    controller: _total,
                    hint: decimals == 0 ? 'Ex. 4 500' : 'Ex. 4 500,00',
                    semanticLabel: 'Total dû',
                    readOnly: locked,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    invalid: errors.containsKey(OpeningField.total),
                    onChanged: (value) => model.edit(total: value),
                  ),
                ),
                if (model.expanded)
                  KitFieldRow(
                    label: 'Montant déjà payé ($symbol)',
                    error: errors[OpeningField.paid],
                    child: KitTextField(
                      controller: _paid,
                      hint: decimals == 0 ? 'Ex. 2 000' : 'Ex. 2 000,00',
                      semanticLabel: 'Montant déjà payé',
                      readOnly: locked,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      invalid: errors.containsKey(OpeningField.paid),
                      onChanged: (value) => model.edit(paid: value),
                    ),
                  ),
              ],
            ),
            OpeningRest(
              text: form.restMinor == null
                  ? '—'
                  : Formatters.money(form.restMinor!, currency: lease.currency),
            ),
          ],
        ),
        const KitSection(title: 'Origine'),
        KitFieldGroup(
          children: [
            KitFieldRow(
              label: 'Date de migration',
              required: true,
              error: errors[OpeningField.date],
              child: KitTextField(
                controller: _date,
                hint: 'jj/mm/aaaa',
                semanticLabel: 'Date de migration',
                readOnly: locked,
                keyboardType: TextInputType.number,
                invalid: errors.containsKey(OpeningField.date),
                onChanged: (value) => model.edit(date: value),
              ),
            ),
            if (model.expanded)
              KitFieldRow(
                label: 'Source',
                child: KitTextField(
                  controller: _source,
                  hint: 'Ex. Gérance Plus (ancien logiciel)',
                  semanticLabel: 'Source',
                  readOnly: locked,
                  onChanged: (value) => model.edit(source: value),
                ),
              ),
            if (model.expanded)
              KitFieldRow(
                label: 'Note',
                error: errors[OpeningField.note],
                child: OpeningNoteField(
                  controller: _note,
                  length: form.note.length,
                  invalid: errors.containsKey(OpeningField.note),
                  readOnly: locked,
                  onChanged: (value) => model.edit(note: value),
                ),
              ),
          ],
        ),
        if (!model.expanded)
          Align(
            alignment: Alignment.centerLeft,
            child: KitTextButton(
              label: 'Ajouter des détails · 3 champs facultatifs',
              icon: KitIcons.plusCircle,
              onPressed: model.expand,
            ),
          ),
        if (model.message != null)
          Semantics(
            liveRegion: true,
            child: Text(model.message!, style: KitText.error),
          ),
      ],
    );
  }

  Widget _dock(
    BuildContext context,
    OpeningBalanceViewModel model,
    OpeningLease lease,
  ) {
    if (model.locked) {
      final installment = model.installmentId;
      return KitDock(
        primaryLabel: 'Retour à la fiche du locataire',
        onPrimary: () => Navigator.of(context).pop(),
        left: installment == null
            ? null
            : KitDockAction(
                label: 'Voir la quittance de reprise',
                onPressed: () => Navigator.of(context).pushNamed(
                  RentRoutes.installment,
                  arguments: ResourceArgs(installment),
                ),
              ),
      );
    }
    final form = model.form(lease);
    final missing = form.missing;
    final invalid = model.errors.isNotEmpty;
    return KitDock(
      primaryLabel: 'Enregistrer le solde',
      primaryBusy: model.busy,
      onPrimary: () => _save(model),
      note: invalid
          ? const Text(
              'Corrigez les champs signalés en rouge.',
              style: KitText.error,
            )
          : missing > 0
          ? KitDockCounter(
              count: missing,
              label: missing > 1 ? 'champs requis' : 'champ requis',
            )
          : null,
    );
  }

  static String _symbol(String currency) => switch (currency) {
    'EUR' => '€',
    'XOF' || 'XAF' => 'FCFA',
    _ => currency,
  };
}
