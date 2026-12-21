import 'lease_info.dart';

class const RentList<T>({
  required final List<T> items,
  required final bool truncated,
  final LeaseDirectory directory = LeaseDirectory.empty,
  final bool directoryFailed = false,
}) {}
