import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/catalog_models.dart';
import '../models/draft_input.dart';
import '../models/invoice_detail.dart';
import '../services/invoicing_lookup_service.dart';
import '../services/invoicing_service.dart';
import 'invoicing_errors.dart';

/// Ce qu'il faut pour saisir un brouillon : devise de l'agence, natures de
/// ligne, taux de TVA en vigueur, et le brouillon à modifier le cas échéant.
class const InvoiceFormContext({
  required final String currency,
  required final List<CatalogTerm> itemTerms,
  required final List<TaxRateOption> taxRates,
  final InvoiceDetail? draft,
  final PartyContact? recipient,
}) {}

class InvoiceFormViewModel(
  final InvoicingService _service,
  final InvoicingLookupService _lookup,
  final String organization, {
  final String? draftId,
  final DateTime Function() clock = DateTime.now,
  super.logger,
}) extends AsyncViewModel<InvoiceFormContext>
    with IdempotentWrites<InvoiceFormContext> {
  InvoiceDetail? _saved;

  InvoiceDetail? get saved => _saved;

  @override
  Future<InvoiceFormContext> fetch() async {
    final draft = draftId == null
        ? null
        : await _service.invoice(organization, draftId!);
    if (draft != null && !draft.canEdit) {
      throw const ApiException(
        statusCode: 409,
        message: 'Seul un brouillon peut être modifié.',
      );
    }
    final currency = draft?.currency ?? await _service.currency(organization);
    final today = clock();
    return InvoiceFormContext(
      currency: currency,
      itemTerms: [
        for (final term in await _lookup.itemTerms(organization))
          if (term.isUsable) term,
      ],
      taxRates: TaxRateOption.from(
        await _lookup.taxRates(organization),
        DateTime(today.year, today.month, today.day),
      ),
      draft: draft,
      recipient: draft == null
          ? null
          : await _lookup.party(organization, draft.recipientPartyId),
    );
  }

  @override
  String messageFor(ApiException error) => InvoicingErrors.message(error);

  Future<WriteResult> save(DraftInput input) {
    final draft = state.dataOrNull?.draft;
    return write(
      'draft|${draft?.id}|${draft?.lockVersion}|${input.fingerprint}',
      (key) async {
        _saved = draft == null
            ? await _service.createDraft(
                organization,
                input,
                idempotencyKey: key,
              )
            : await _service.updateDraft(
                organization,
                draft,
                input,
                idempotencyKey: key,
              );
      },
    );
  }
}
