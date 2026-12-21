import '../../../../../core/services/api_client.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../../../../../core/utils/json_reader.dart';
import '../../../../../core/utils/path_ids.dart';
import '../models/commands.dart';
import '../models/owner_funds_enums.dart';
import '../models/payout_request.dart';
import 'owner_funds_http.dart';

class const PayoutRequestService(final ApiClient _api) {
  Future<List<PayoutAccountRequest>> list(
    String organization,
    RequestStatus status,
  ) => CursorPages.collect(
    (cursor) async => PayoutAccountRequest.page(
      await OwnerFundsHttp.get(
        _api,
        organization,
        '/owner-funds/payout-account-requests',
        query: {
          'per_page': CursorPages.pageSize,
          'status': status.key,
          'cursor': ?cursor,
        },
      ),
    ),
  );

  Future<PayoutAccountRequest> approve(
    String organization,
    PayoutAccountRequest request,
    ApproveCommand command,
  ) => _decide(organization, request, 'approve', {
    'lock_version': request.lockVersion,
    'iban': command.iban,
    'holder_name': command.holderName,
  });

  Future<PayoutAccountRequest> reject(
    String organization,
    PayoutAccountRequest request,
    String reason,
  ) => _decide(organization, request, 'reject', {
    'lock_version': request.lockVersion,
    'reason': reason,
  });

  Future<DownloadedFile> proof(String organization, String requestId) =>
      OwnerFundsHttp.file(
        _api,
        organization,
        '/owner-funds/payout-account-requests/${PathIds.uuid(requestId)}/proof',
        allowed: const {'application/pdf', 'image/jpeg', 'image/png'},
      );

  Future<PayoutAccountRequest> _decide(
    String organization,
    PayoutAccountRequest request,
    String action,
    Map<String, Object?> body,
  ) async => PayoutAccountRequest.fromJson(
    Json.data(
      await OwnerFundsHttp.post(
        _api,
        organization,
        '/owner-funds/payout-account-requests/${PathIds.uuid(request.id)}/$action',
        body: body,
      ),
      'demande',
    ),
  );
}
