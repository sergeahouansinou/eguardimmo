import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/formatters.dart';
import '../../planning/models/date_input.dart';
import '../../planning/widgets/planning_body.dart';
import '../../shared/planche/planche.dart';
import '../../suppliers/services/document_file_picker.dart';
import '../models/contract_formats.dart';
import '../models/supplier_contract.dart';
import '../viewmodels/contract_form_viewmodel.dart';
import '../widgets/contract_form_sections.dart';
import '../widgets/contract_renew_sheet.dart';

/// Planche 131 : nouveau contrat fournisseur, ou modification d'un brouillon
/// ou d'un contrat actif.
class const ContractFormScreen({super.key, final SupplierContract? editing})
    extends StatefulWidget {
  @override
  State<ContractFormScreen> createState() => _ContractFormScreenState();
}

class _ContractFormScreenState() extends State<ContractFormScreen> {
  late final _title = TextEditingController(text: widget.editing?.title);
  late final _description = TextEditingController(
    text: widget.editing?.description,
  );
  late final _start = TextEditingController(
    text: widget.editing == null
        ? ''
        : DateInput.format(widget.editing!.startsOn),
  );
  late final _end = TextEditingController(
    text: widget.editing?.endsOn == null
        ? ''
        : DateInput.format(widget.editing!.endsOn!),
  );
  late final _notice = TextEditingController(
    text: widget.editing?.renewalNoticeDays?.toString(),
  );
  late final _contact = TextEditingController(
    text: widget.editing?.contactName,
  );
  TextEditingController? _amount;
  late bool _more =
      widget.editing?.description != null ||
      widget.editing?.contactName != null;

  @override
  void dispose() {
    for (final controller in [
      _title,
      _description,
      _start,
      _end,
      _notice,
      _contact,
    ]) {
      controller.dispose();
    }
    _amount?.dispose();
    super.dispose();
  }

  void _sync(ContractFormViewModel viewModel) {
    void put(TextEditingController controller, String text) {
      if (controller.text != text) controller.text = text;
    }

    put(_title, viewModel.title);
    if (_amount case final amount?) put(amount, viewModel.amount);
    put(_start, viewModel.start);
    put(_end, viewModel.end);
    put(_notice, viewModel.notice);
    put(_contact, viewModel.contact);
  }

  Future<void> _renew(
    ContractFormViewModel viewModel,
    List<SupplierContract> renewable,
  ) async {
    final choices = [
      for (final contract in renewable)
        if (viewModel.supplier == null ||
            contract.supplier.id == viewModel.supplier!.id)
          contract,
    ];
    final picked = await showContractRenewSheet(context, choices);
    if (picked == null || !mounted) return;
    viewModel.renew(picked);
    _sync(viewModel);
    setState(() {});
  }

  Future<void> _pickDocument(ContractFormViewModel viewModel) async {
    if (viewModel.document != null) {
      viewModel.setDocument(null);
      return;
    }
    try {
      final picked = await context.read<DocumentFilePicker>().pick();
      if (picked != null) viewModel.setDocument(picked);
    } on DocumentRejected catch (error) {
      if (mounted) showPlancheToast(context, error.message, error: true);
    }
  }

  Future<void> _submit(ContractFormViewModel viewModel) async {
    final result = await viewModel.submit();
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        final problem = viewModel.attachmentError;
        showPlancheToast(
          context,
          problem ??
              (viewModel.isEditing
                  ? 'Contrat modifié'
                  : 'Contrat créé avec succès'),
          error: problem != null,
        );
        Navigator.of(context).pop(viewModel.saved);
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored() || null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ContractFormViewModel>();
    final missing = viewModel.missingCount;
    final editing = viewModel.isEditing;
    return PlanchePage(
      header: PlancheDetailHeader(
        title: editing ? 'Modifier le contrat' : 'Nouveau contrat',
      ),
      dock: PlancheDock(
        lead: missing > 0
            ? PlancheDockCounter(
                value: '$missing',
                label: missing > 1 ? 'champs requis' : 'champ requis',
              )
            : null,
        primary: PlancheDockButton.primary(
          label: editing ? 'Enregistrer' : 'Créer le contrat',
          loading: viewModel.busy,
          onPressed: viewModel.busy ? null : () => _submit(viewModel),
        ),
      ),
      body: PlanningBody<ContractFormData>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, data) {
          final currency = currencySymbolOf(data.currency);
          final document = viewModel.document;
          final amount = _amount ??= TextEditingController(
            text: viewModel.amount,
          );
          return PlancheScroll(
            hasDock: true,
            children: [
              if (!editing && data.renewable.isNotEmpty)
                PlancheExpressBar(
                  items: [
                    PlancheExpressItem(
                      icon: PlancheIcons.sync,
                      label: 'Renouveler',
                      onTap: () => _renew(viewModel, data.renewable),
                    ),
                  ],
                  message: viewModel.expressMessage,
                  onUndo: viewModel.expressMessage == null
                      ? null
                      : () {
                          viewModel.undoExpress();
                          _sync(viewModel);
                        },
                ),
              if (!editing) ...[
                const PlancheSectionHeader(title: 'Fournisseur'),
                ContractSupplierPicker(
                  suppliers: data.suppliers,
                  selected: viewModel.supplier,
                  error: viewModel.supplierError,
                  onSelected: viewModel.pickSupplier,
                ),
              ],
              const PlancheSectionHeader(title: 'Contrat'),
              PlancheFieldGroup(
                children: [
                  PlancheField(
                    label: 'Titre',
                    required: true,
                    error: viewModel.titleError,
                    child: PlancheTextInput(
                      controller: _title,
                      hint: 'Titre du contrat…',
                      semanticLabel: 'Titre',
                      maxLength: 160,
                      invalid: viewModel.titleError != null,
                      onChanged: viewModel.setTitle,
                    ),
                  ),
                  if (_more)
                    PlancheField(
                      label: 'Description',
                      stacked: true,
                      child: PlancheTextInput(
                        controller: _description,
                        boxed: true,
                        maxLines: 3,
                        maxLength: 1000,
                        hint: 'Description du contrat (facultatif)…',
                        semanticLabel: 'Description',
                        onChanged: viewModel.setDescription,
                      ),
                    ),
                  PlancheField(
                    label: 'Propriété',
                    stacked: true,
                    child: ContractPropertyChips(
                      properties: data.properties,
                      selectedId: viewModel.propertyId,
                      onSelected: viewModel.setProperty,
                    ),
                  ),
                ],
              ),
              const PlancheSectionHeader(title: 'Financier'),
              PlancheFieldGroup(
                children: [
                  PlancheField(
                    label: 'Montant ($currency)',
                    required: true,
                    error: viewModel.amountError,
                    child: PlancheTextInput(
                      controller: amount,
                      hint: '0,00',
                      semanticLabel: 'Montant',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      invalid: viewModel.amountError != null,
                      onChanged: viewModel.setAmount,
                    ),
                  ),
                  PlancheField(
                    label: 'Fréquence',
                    stacked: true,
                    child: ContractFrequencyChips(
                      selected: viewModel.frequency,
                      onSelected: viewModel.setFrequency,
                    ),
                  ),
                ],
              ),
              const PlancheSectionHeader(title: 'Période'),
              PlancheFieldGroup(
                children: [
                  ContractFieldPair(
                    first: PlancheField(
                      label: 'Date de début',
                      required: true,
                      stacked: true,
                      error: viewModel.startError,
                      child: PlancheTextInput(
                        controller: _start,
                        hint: 'JJ/MM/AAAA',
                        semanticLabel: 'Date de début',
                        keyboardType: TextInputType.number,
                        inputFormatters: [DateSlashFormatter()],
                        invalid: viewModel.startError != null,
                        onChanged: viewModel.setStart,
                      ),
                    ),
                    second: PlancheField(
                      label: 'Date de fin',
                      stacked: true,
                      error: viewModel.endError,
                      child: PlancheTextInput(
                        controller: _end,
                        hint: 'JJ/MM/AAAA',
                        semanticLabel: 'Date de fin',
                        keyboardType: TextInputType.number,
                        inputFormatters: [DateSlashFormatter()],
                        invalid: viewModel.endError != null,
                        onChanged: viewModel.setEnd,
                      ),
                    ),
                  ),
                ],
              ),
              const PlancheSectionHeader(title: 'Renouvellement'),
              PlancheFieldGroup(
                children: [
                  PlancheSwitchRow(
                    label: 'Renouvellement automatique',
                    hint: 'Reconduit le contrat à son échéance',
                    value: viewModel.autoRenew,
                    onChanged: (_) => viewModel.toggleAutoRenew(),
                  ),
                  if (viewModel.autoRenew)
                    PlancheField(
                      label: 'Préavis (jours)',
                      error: viewModel.noticeError,
                      child: PlancheTextInput(
                        controller: _notice,
                        hint: '30',
                        semanticLabel: 'Préavis en jours',
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        invalid: viewModel.noticeError != null,
                        onChanged: viewModel.setNotice,
                      ),
                    ),
                ],
              ),
              if (_more) ...[
                const PlancheSectionHeader(title: 'Contact'),
                PlancheFieldGroup(
                  children: [
                    PlancheField(
                      label: 'Personne de contact',
                      child: PlancheTextInput(
                        controller: _contact,
                        hint: 'Nom du contact pour ce contrat…',
                        semanticLabel: 'Personne de contact',
                        maxLength: 120,
                        onChanged: viewModel.setContact,
                      ),
                    ),
                  ],
                ),
              ],
              const PlancheSectionHeader(title: 'Document'),
              PlancheDropZone(
                label: document == null
                    ? 'Joindre un document (PDF, image…)'
                    : '${document.name} · ${Formatters.fileSize(document.bytes.length)} (appuyer pour retirer)',
                icon: document == null
                    ? PlancheIcons.paperclip
                    : PlancheIcons.checkCircle,
                onTap: () => _pickDocument(viewModel),
              ),
              const PlancheNote(text: 'PDF, JPEG, PNG ou WebP, 10 Mo au plus.'),
              if (!_more)
                PlancheMoreRow(
                  label: 'Ajouter des détails · 2 champs facultatifs',
                  onTap: () => setState(() => _more = true),
                ),
            ],
          );
        },
      ),
    );
  }
}
