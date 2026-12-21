import '../../../../../core/state/async_view_model.dart';
import '../models/lease_info.dart';
import '../services/rent_read_service.dart';

class LeaseSearchViewModel(
  final RentReadService _read,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<LeaseInfo>> {
  String _query = '';
  bool _truncated = false;

  bool get truncated => _truncated;

  Future<void> search(String query) {
    _query = query.trim();
    return load(keepPrevious: false);
  }

  @override
  Future<List<LeaseInfo>> fetch() async {
    final read = await _read.leaseChoices(organization, query: _query);
    _truncated = read.truncated;
    return read.items;
  }
}
