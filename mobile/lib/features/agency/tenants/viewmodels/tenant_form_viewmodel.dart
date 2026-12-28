import '../../../../core/services/api_exception.dart';
import '../../../../core/services/attachment_picker.dart';
import '../../../../core/services/file_rejected_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../../../core/utils/idempotency_key.dart';
import '../../documents/models/document_file_rules.dart';
import '../../documents/models/library_document.dart';
import '../models/tenant_form_data.dart';
import '../models/tenant_form_values.dart';
import '../models/tenant_input.dart';
import '../models/tenant_party.dart';
import '../models/tenant_summary.dart';
import '../services/tenant_documents_service.dart';
import '../services/tenants_service.dart';

/// Résultat d'une création : la fiche existe toujours ; l'invitation et la
/// pièce jointe sont des étapes à part dont l'échec est dit à l'utilisateur.
class const TenantSaveReport({
  required final String id,
  final bool invited = false,
  final String? inviteFailure,
  final String? scanFailure,
}) {}

class TenantFormViewModel(
  final TenantsService _service,
  final TenantDocumentsService _documents,
  final String organization,
  final String? partyId, {
  final TenantFormValues? prefill,
  super.logger,
}) extends AsyncViewModel<TenantFormData>
    with IdempotentWrites<TenantFormData> {
  TenantSaveReport? report;

  @override
  Future<TenantFormData> fetch() async {
    final id = partyId;
    if (id == null) return TenantFormData(prefill: prefill);
    final profile = await _service.profile(organization, id);
    final access = await _service.access(organization, id);
    final lines = await _service.tenancies(organization, id);
    return TenantFormData(
      profile: profile,
      access: access,
      state: TenantState.of(lines),
      identity: await _identity(id),
    );
  }

  Future<LibraryDocument?> _identity(String id) async {
    try {
      final documents = await _documents.list(organization, id);
      final identities = [
        for (final document in documents)
          if (TenantDocumentsService.isIdentity(document)) document,
      ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return identities.firstOrNull;
    } on ApiException catch (error) {
      if (error.isForbidden || error.statusCode == 402) return null;
      rethrow;
    }
  }

  Future<List<PartySummary>> duplicatesOf(String first, String last) async {
    final needle = _fold('$first $last');
    final reversed = _fold('$last $first');
    final found = await _service.search(organization, '$first $last');
    return [
      for (final party in found)
        if (!party.isAnonymized &&
            party.archivedAt == null &&
            party.kind == PartyKind.person &&
            (_fold(party.name) == needle || _fold(party.name) == reversed))
          party,
    ];
  }

  static String _fold(String text) =>
      text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  Future<WriteResult> create(
    TenantInput input, {
    required bool allowDuplicate,
    required bool invite,
    PickedAttachment? scan,
  }) {
    report = null;
    return write('create|${IdempotencyKey.generate()}', (_) async {
      final id = await _service.create(
        organization,
        input,
        allowDuplicate: allowDuplicate,
      );
      var invited = false;
      String? inviteFailure;
      String? scanFailure;
      if (invite) {
        try {
          await _service.inviteAccess(
            organization,
            id,
            email: input.email.trim(),
          );
          invited = true;
        } on ApiException catch (error) {
          inviteFailure = ApiErrorText.of(error);
        }
      }
      if (scan != null) {
        scanFailure = await _attach(id, scan, identity: true);
      }
      report = TenantSaveReport(
        id: id,
        invited: invited,
        inviteFailure: inviteFailure,
        scanFailure: scanFailure,
      );
    });
  }

  Future<WriteResult> update(TenantInput input) {
    final profile = state.dataOrNull?.profile;
    if (profile == null) {
      return Future.value(const WriteRefused(AsyncViewModel.genericFailure));
    }
    return write('update|${IdempotencyKey.generate()}', (_) async {
      await _service.update(organization, profile, input);
      await load();
    });
  }

  Future<WriteResult> replaceIdentity(PickedAttachment file) {
    final id = partyId;
    if (id == null) {
      return Future.value(const WriteRefused(AsyncViewModel.genericFailure));
    }
    final problem = DocumentFileRules.problem(file.bytes);
    if (problem != null) return Future.value(WriteRefused(problem));
    return write('identity|${file.name}|${file.bytes.length}', (_) async {
      await _documents.deposit(organization, id, file, identity: true);
      await load();
    });
  }

  Future<WriteResult> invite(String email) {
    final id = partyId;
    if (id == null) {
      return Future.value(const WriteRefused(AsyncViewModel.genericFailure));
    }
    return write('invite|$email', (_) async {
      await _service.inviteAccess(organization, id, email: email);
      await load();
    });
  }

  Future<WriteResult> revoke() {
    final id = partyId;
    if (id == null) {
      return Future.value(const WriteRefused(AsyncViewModel.genericFailure));
    }
    return write('revoke', (_) async {
      await _service.revokeAccess(organization, id);
      await load();
    });
  }

  Future<WriteResult> archive() {
    final id = partyId;
    if (id == null) {
      return Future.value(const WriteRefused(AsyncViewModel.genericFailure));
    }
    return write('archive', (_) async {
      await _service.setArchived(organization, id, archived: true);
    });
  }

  Future<String?> _attach(
    String id,
    PickedAttachment file, {
    required bool identity,
  }) async {
    try {
      await _documents.deposit(organization, id, file, identity: identity);
      return null;
    } on ApiException catch (error) {
      return ApiErrorText.of(error);
    } on FileRejectedException catch (error) {
      return error.message;
    }
  }
}
