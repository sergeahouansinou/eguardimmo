import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/rent_batches.dart';
import '../models/rent_list.dart';
import '../models/rent_rows.dart';
import '../services/rent_read_service.dart';
import '../services/rent_write_service.dart';
import 'directory_loading.dart';

enum InstallmentFilter(
  final String label,
  final String? status,
  final bool overdue,
) {
  all('Toutes', null, false),
  late('En retard', null, true),
  upcoming('À venir', 'upcoming', false),
  issued('Impayées', 'issued', false),
  partiallyPaid('Partielles', 'partially_paid', false),
  paid('Payées', 'paid', false),
  cancelled('Annulées', 'cancelled', false),
}

class InstallmentsViewModel(
  final RentReadService _read,
  final RentWriteService _writes,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<RentList<InstallmentRow>>
    with IdempotentWrites<RentList<InstallmentRow>> {
  InstallmentFilter _filter = InstallmentFilter.all;
  DateTime? _from;
  DateTime? _to;
  BatchReport? _report;

  InstallmentFilter get filter => _filter;
  DateTime? get from => _from;
  DateTime? get to => _to;
  BatchReport? get report => _report;
  bool get hasPeriod => _from != null || _to != null;

  Future<void> select(InstallmentFilter filter) {
    if (filter == _filter) return Future.value();
    _filter = filter;
    return load(keepPrevious: false);
  }

  Future<void> setPeriod(DateTime? from, DateTime? to) {
    _from = from;
    _to = to;
    return load(keepPrevious: false);
  }

  @override
  Future<RentList<InstallmentRow>> fetch() async {
    final directory = readDirectory(_read, organization);
    final read = await _read.installments(
      organization,
      status: _filter.status,
      dueFrom: _from,
      dueTo: _to,
      overdue: _filter.overdue,
    );
    final names = await directory;
    return RentList(
      items: [
        for (final item in read.items) InstallmentRow.of(item, names.directory),
      ],
      truncated: read.truncated,
      directory: names.directory,
      directoryFailed: names.failed,
    );
  }

  Future<WriteResult> issueDueNotices() async {
    _report = null;
    final result = await write('issue-due', (key) async {
      _report = await _writes.issueDueNotices(
        organization,
        idempotencyKey: key,
      );
    });
    if (result is WriteDone) await load();
    return result;
  }
}
