import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../planning/widgets/planning_body.dart';
import '../../shared/planche/planche.dart';
import '../models/supplier_profile.dart';
import '../models/trade_term.dart';
import '../viewmodels/supplier_form_viewmodel.dart';
import '../widgets/supplier_contact_picker.dart';
import '../widgets/supplier_trades_field.dart';

/// Planches 129 : nouveau fournisseur (contact de l'annuaire) ou
/// modification des conditions d'un fournisseur existant.
class const SupplierFormScreen({super.key, final SupplierProfile? editing})
    extends StatefulWidget {
  @override
  State<SupplierFormScreen> createState() => _SupplierFormScreenState();
}

class _SupplierFormScreenState() extends State<SupplierFormScreen> {
  late final _payment = TextEditingController(
    text: widget.editing?.paymentTermsDays?.toString(),
  );
  late final _note = TextEditingController(text: widget.editing?.internalNote);
  late bool _more =
      widget.editing?.paymentTermsDays != null ||
      widget.editing?.internalNote != null;

  @override
  void dispose() {
    _payment.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit(SupplierFormViewModel viewModel) async {
    final result = await viewModel.submit();
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showPlancheToast(
          context,
          viewModel.isEditing
              ? 'Fournisseur modifié'
              : 'Fournisseur créé avec succès',
        );
        Navigator.of(context).pop(viewModel.saved);
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored() || null:
        break;
    }
  }

  Future<void> _repeat(SupplierFormViewModel viewModel) async {
    final message = await viewModel.repeatLast();
    if (!mounted) return;
    if (message != null) {
      showPlancheToast(context, message, error: true);
      return;
    }
    _payment.text = viewModel.payment;
    if (viewModel.payment.isNotEmpty) setState(() => _more = true);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SupplierFormViewModel>();
    final editing = widget.editing;
    final missing = viewModel.missingCount;
    final contact = viewModel.contact;
    return PlanchePage(
      header: PlancheDetailHeader(
        title: editing == null
            ? 'Nouveau fournisseur'
            : 'Modifier le fournisseur',
      ),
      dock: PlancheDock(
        lead: missing > 0
            ? PlancheDockCounter(
                value: '$missing',
                label: missing > 1 ? 'champs requis' : 'champ requis',
              )
            : null,
        primary: PlancheDockButton.primary(
          label: editing == null ? 'Créer le fournisseur' : 'Enregistrer',
          loading: viewModel.busy,
          onPressed: viewModel.busy ? null : () => _submit(viewModel),
        ),
      ),
      body: PlanningBody<List<TradeTerm>>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, terms) => PlancheScroll(
          hasDock: true,
          children: [
            if (editing == null)
              PlancheExpressBar(
                items: [
                  PlancheExpressItem(
                    icon: PlancheIcons.document,
                    label: 'Dernier fournisseur',
                    onTap: () => _repeat(viewModel),
                  ),
                ],
                message: viewModel.expressMessage,
                onUndo: viewModel.expressMessage == null
                    ? null
                    : () {
                        viewModel.undoExpress();
                        _payment.text = viewModel.payment;
                      },
              ),
            const PlancheSectionHeader(title: 'Contact de l’annuaire'),
            if (editing != null)
              SupplierChosenContact(
                name: editing.name,
                rows: [
                  if (editing.contact?.phone case final phone?)
                    ('Téléphone', phone),
                  if (editing.contact?.address case final address?)
                    ('Adresse', address.oneLine),
                ],
              )
            else ...[
              SupplierContactPicker(
                selected: contact,
                error: viewModel.contactError,
                onSelected: viewModel.pickContact,
              ),
              if (contact != null)
                SupplierChosenContact(
                  name: contact.name,
                  rows: [
                    if (contact.email != null) ('E-mail', contact.email!),
                    if (contact.phone != null) ('Téléphone', contact.phone!),
                  ],
                ),
            ],
            const PlancheSectionHeader(title: 'Métiers'),
            PlancheFieldGroup(
              children: [
                SupplierTradesField(
                  terms: [
                    for (final term in terms)
                      if (term.selectable || viewModel.trades.contains(term.id))
                        term,
                  ],
                  selected: viewModel.trades,
                  onToggle: viewModel.toggleTrade,
                ),
              ],
            ),
            const PlancheSectionHeader(title: 'Conditions'),
            PlancheFieldGroup(
              children: [
                PlancheSwitchRow(
                  label: 'Fournisseur préféré',
                  hint: 'Proposé en premier pour les interventions',
                  value: viewModel.preferred,
                  onChanged: (_) => viewModel.togglePreferred(),
                ),
                if (_more)
                  PlancheField(
                    label: 'Délai de paiement (jours)',
                    error: viewModel.paymentError,
                    child: PlancheTextInput(
                      controller: _payment,
                      hint: 'Ex. 30',
                      semanticLabel: 'Délai de paiement en jours',
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      invalid: viewModel.paymentError != null,
                      onChanged: viewModel.setPayment,
                    ),
                  ),
              ],
            ),
            if (_more) ...[
              const PlancheSectionHeader(title: 'Note interne'),
              PlancheFieldGroup(
                children: [
                  PlancheField(
                    label: 'Note',
                    stacked: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 4,
                      children: [
                        PlancheTextInput(
                          controller: _note,
                          boxed: true,
                          maxLines: 4,
                          maxLength: 500,
                          hint: 'Note visible de l’équipe uniquement (facultatif)…',
                          semanticLabel: 'Note interne',
                          onChanged: (value) {
                            viewModel.setNote(value);
                            setState(() {});
                          },
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            '${_note.text.length} / 500',
                            style: PlancheText.t3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ] else
              PlancheMoreRow(
                label: 'Ajouter des détails · 2 champs facultatifs',
                onTap: () => setState(() => _more = true),
              ),
          ],
        ),
      ),
    );
  }
}
