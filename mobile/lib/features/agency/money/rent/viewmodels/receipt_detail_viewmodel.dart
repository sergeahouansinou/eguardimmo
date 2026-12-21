import '../../../../../core/state/async_view_model.dart';
import '../models/rent_receipt.dart';
import '../services/rent_read_service.dart';

class ReceiptDetailViewModel(
  final RentReadService _read,
  final String organization,
  final String receiptId, {
  super.logger,
}) extends AsyncViewModel<RentReceipt> {
  @override
  Future<RentReceipt> fetch() => _read.receipt(organization, receiptId);
}
