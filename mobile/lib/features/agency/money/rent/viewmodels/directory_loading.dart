import '../../../../../core/services/api_exception.dart';
import '../models/lease_info.dart';
import '../services/rent_read_service.dart';

typedef DirectoryRead = ({LeaseDirectory directory, bool failed});
Future<DirectoryRead> readDirectory(
  RentReadService service,
  String organization,
) async {
  try {
    return (
      directory: await service.leaseDirectory(organization),
      failed: false,
    );
  } on ApiException {
    return (directory: LeaseDirectory.empty, failed: true);
  }
}
