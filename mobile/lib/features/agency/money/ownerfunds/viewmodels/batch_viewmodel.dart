import '../../../../../core/services/api_client.dart';
import '../../../../../core/services/api_exception.dart';
import '../../../../../core/services/file_rejected_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/batch_context.dart';
import '../models/commands.dart';
import '../models/name_book.dart';
import '../models/payout_batch.dart';
import '../models/support.dart';
import '../services/owner_funds_reporting_service.dart';
import '../services/payout_service.dart';

class const BatchView({
  required final PayoutBatch batch,
  required final Tolerant<BatchContext> context,
  required final NameBook names,
}) {
  String nameOf(PayoutItem item) {
    final line = context.value?.lines[item.id];
    return line?.mandant.name ?? names.of(item.mandantId);
  }
}

/// Fiche d'un lot : lignes par mandant et actions. Toute écriture relit le
/// lot ensuite ; un conflit de version (409) le recharge aussi.
class BatchViewModel(
  final PayoutService _payouts,
  final OwnerFundsReportingService _reporting,
  final String organization,
  final String batchId, {
  super.logger,
}) extends AsyncViewModel<BatchView> with IdempotentWrites<BatchView> {
  static const accountChangedCode = 'payout_account_changed';

  final Set<String> _accountChanged = {};

  bool accountChangedFor(String itemId) => _accountChanged.contains(itemId);

  @override
  Future<BatchView> fetch() async {
    final batch = await _payouts.batch(organization, batchId);
    final context = await Tolerant.capture(
      () => _reporting.batchContext(organization, batchId),
    );
    final known = {
      for (final line in context.value?.lines.values ?? const <BatchLine>[])
        line.mandant.id: line.mandant.name,
    };
    final unknown = [
      for (final item in batch.items ?? const <PayoutItem>[])
        if (!known.containsKey(item.mandantId)) item.mandantId,
    ];
    final fetched = unknown.isEmpty || context.value != null
        ? NameBook.empty
        : await _reporting.names(organization, unknown);
    return BatchView(
      batch: batch,
      context: context,
      names: NameBook(known).merged(fetched),
    );
  }

  PayoutBatch? get _batch => state.dataOrNull?.batch;

  Future<WriteResult> toggle(PayoutItem item, {required bool include}) {
    final batch = _batch;
    if (batch == null) return Future.value(const WriteIgnored());
    return _settle(
      write(
        '${include ? 'include' : 'exclude'}|${item.id}|${batch.lockVersion}',
        (key) => _payouts.toggle(
          organization,
          batch,
          item,
          include: include,
          key: key,
        ),
      ),
    );
  }

  Future<WriteResult> validate(ReauthRunner reauth) {
    final batch = _batch;
    if (batch == null) return Future.value(const WriteIgnored());
    return _settle(
      write(
        'validate|${batch.id}|${batch.lockVersion}',
        (key) => reauth(() => _payouts.validate(organization, batch, key: key)),
      ),
    );
  }

  Future<WriteResult> cancel(String reason, ReauthRunner reauth) {
    final batch = _batch;
    if (batch == null) return Future.value(const WriteIgnored());
    return _settle(
      write(
        'cancel|${batch.id}|${batch.lockVersion}|$reason',
        (key) => reauth(
          () => _payouts.cancel(organization, batch, reason, key: key),
        ),
      ),
    );
  }

  Future<WriteResult> execute(
    PayoutItem item,
    ExecuteCommand command,
    ReauthRunner reauth,
  ) => _settle(
    write('execute|${item.id}|${command.fingerprint}', (key) async {
      try {
        await reauth(
          () => _payouts.execute(organization, item, command, key: key),
        );
      } on ApiException catch (error) {
        if (error.code == accountChangedCode) {
          _accountChanged.add(item.id);
          notifySafely();
        }
        rethrow;
      }
    }),
  );

  Future<WriteResult> fail(
    PayoutItem item,
    String reason,
    ReauthRunner reauth,
  ) => _settle(
    write(
      'fail|${item.id}|$reason',
      (key) =>
          reauth(() => _payouts.fail(organization, item, reason, key: key)),
    ),
  );

  Future<WriteResult> returned(
    PayoutItem item,
    String reason,
    ReauthRunner reauth,
  ) => _settle(
    write(
      'return|${item.id}|$reason',
      (key) =>
          reauth(() => _payouts.returned(organization, item, reason, key: key)),
    ),
  );

  /// Récupère le CSV du lot ; [deliver] le remet au partage du système.
  Future<WriteResult> export(
    ReauthRunner reauth,
    Future<void> Function(DownloadedFile file) deliver,
  ) => write('export|$batchId', (_) async {
    late DownloadedFile file;
    await reauth(() async {
      try {
        file = await _payouts.export(organization, batchId);
      } on FileRejectedException catch (error) {
        throw ApiException(statusCode: null, message: error.message);
      }
    });
    await deliver(file);
  });

  Future<WriteResult> _settle(Future<WriteResult> pending) async {
    final result = await pending;
    final stale = result is WriteRefused && result.status == 409;
    if (result is WriteDone || stale) await load();
    return result;
  }
}
