import '../../../../../core/state/async_view_model.dart';
import '../models/rent_list.dart';
import '../models/rent_rows.dart';
import '../services/rent_read_service.dart';
import 'directory_loading.dart';

enum PaymentFilter(final String label, final String? status) {
  all('Tous', null),
  recorded('Enregistrés', 'recorded'),
  cancelled('Annulés', 'cancelled'),
}

class PaymentsViewModel(
  final RentReadService _read,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<RentList<PaymentRow>> {
  PaymentFilter _filter = PaymentFilter.all;

  PaymentFilter get filter => _filter;

  Future<void> select(PaymentFilter filter) {
    if (filter == _filter) return Future.value();
    _filter = filter;
    return load(keepPrevious: false);
  }

  @override
  Future<RentList<PaymentRow>> fetch() async {
    final directory = readDirectory(_read, organization);
    final read = await _read.payments(organization, status: _filter.status);
    final names = await directory;
    return RentList(
      items: [
        for (final item in read.items) PaymentRow.of(item, names.directory),
      ],
      truncated: read.truncated,
      directory: names.directory,
      directoryFailed: names.failed,
    );
  }
}
