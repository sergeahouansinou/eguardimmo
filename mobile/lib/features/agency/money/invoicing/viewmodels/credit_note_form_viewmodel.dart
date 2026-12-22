import 'dart:async';

import '../../../../../core/models/money.dart';
import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/credit_note_context.dart';
import '../models/invoice_detail.dart';
import '../models/invoice_enums.dart';
import '../models/invoice_query.dart';
import '../models/invoice_row.dart';
import '../models/payment_credit_input.dart';
import '../services/invoicing_service.dart';
import 'invoicing_errors.dart';

/// Ce que l'écran annonce après l'émission : l'avoir, l'envoi demandé (et son
/// éventuel refus) et le sort de la facture d'origine.
class const CreditIssueOutcome({
  required final InvoiceDetail note,
  required final bool originCancelled,
  final bool sendRequested = false,
  final String? sendError,
}) {
  bool get sent => sendRequested && sendError == null;
}

/// Nouvel avoir : factures créditables, puis la facture choisie, le type
/// d'avoir (total ou quantités par ligne) et l'envoi au destinataire.
class CreditNoteFormViewModel(
  final InvoicingService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<InvoiceRow>>
    with IdempotentWrites<List<InvoiceRow>> {
  CreditNoteContext? _context;
  String? _selectedId;
  bool _loadingContext = false;
  String? _contextError;
  bool _full = true;
  bool _send = true;
  Map<String, int> _quantities = const {};

  CreditNoteContext? get context => _context;

  String? get selectedId => _selectedId;

  bool get loadingContext => _loadingContext;

  String? get contextError => _contextError;

  bool get full => _full;

  bool get send => _send;

  Map<String, int> get quantities => _quantities;

  @override
  Future<List<InvoiceRow>> fetch() async {
    final overview = await _service.overview(
      organization,
      const InvoiceQuery(),
    );
    return [
      for (final row in overview.rows)
        if (row.kind == InvoiceKind.invoice &&
            row.status.isCreditable &&
            (row.outstanding?.minor ?? 0) > 0)
          row,
    ];
  }

  @override
  String messageFor(ApiException error) => InvoicingErrors.message(error);

  Future<void> selectInvoice(String id, {bool force = false}) async {
    if (!force && id == _selectedId && _context != null) return;
    _selectedId = id;
    _context = null;
    _contextError = null;
    _loadingContext = true;
    _quantities = const {};
    notifySafely();
    try {
      final invoice = await _service.invoice(organization, id);
      final notes = await _service.creditNotesOf(organization, invoice);
      if (_selectedId != id) return;
      _context = CreditNoteContext.of(invoice, notes);
    } on ApiException catch (error) {
      if (_selectedId != id) return;
      _contextError = InvoicingErrors.message(error);
    } finally {
      if (_selectedId == id) {
        _loadingContext = false;
        notifySafely();
      }
    }
  }

  void setFull(bool value) {
    _full = value;
    notifySafely();
  }

  void setSend(bool value) {
    _send = value;
    notifySafely();
  }

  void step(String lineId, int direction) {
    final context = _context;
    if (context == null) return;
    for (final line in context.invoice.lines) {
      if (line.id != lineId) continue;
      _quantities = {
        ..._quantities,
        lineId: context.step(line, _quantities[lineId] ?? 0, direction),
      };
    }
    notifySafely();
  }

  /// TTC de l'avoir tel que l'écran l'annonce (indicatif).
  CreditPreview? get preview {
    final context = _context;
    if (context == null) return null;
    if (!_full) return context.partial(_quantities);
    final gross = context.fullGross;
    final zero = Money(0, context.currency);
    return CreditPreview(net: zero, tax: zero, gross: gross);
  }

  Money? get outstanding => _context?.invoice.outstanding;

  bool get overOutstanding {
    final gross = preview?.gross.minor ?? 0;
    return gross > (outstanding?.minor ?? 0);
  }

  Future<(WriteResult, CreditIssueOutcome?)> issue(String reason) async {
    final context = _context;
    if (context == null) return (const WriteIgnored(), null);
    final input = _full
        ? CreditNoteInput(reason: reason, full: true)
        : CreditNoteInput(
            reason: reason,
            lines: [
              for (final MapEntry(:key, :value) in _quantities.entries)
                if (value > 0) CreditLineInput(key, value),
            ],
          );
    InvoiceDetail? note;
    final result = await write(
      'credit|${context.invoice.id}|${input.fingerprint}',
      (key) async {
        note = await _service.issueCreditNote(
          organization,
          context.invoice.id,
          input,
          idempotencyKey: key,
        );
      },
    );
    final issued = note;
    if (result is! WriteDone || issued == null) return (result, null);
    String? sendError;
    if (_send) {
      final sent = await write(
        'send|${issued.id}',
        (key) => _service.send(organization, issued.id, idempotencyKey: key),
      );
      if (sent is WriteRefused) sendError = sent.message;
    }
    return (
      result,
      CreditIssueOutcome(
        note: issued,
        originCancelled: await _originCancelled(context.invoice.id),
        sendRequested: _send,
        sendError: sendError,
      ),
    );
  }

  Future<bool> _originCancelled(String id) async {
    try {
      return (await _service.invoice(organization, id)).status ==
          InvoiceStatus.cancelled;
    } on ApiException catch (error) {
      logger.warning('Facture d’origine non relue', error: error);
      return false;
    }
  }
}
