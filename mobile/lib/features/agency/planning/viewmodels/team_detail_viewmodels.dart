import 'package:flutter/foundation.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/team_assignment.dart';
import '../models/team_service.dart';
import '../models/team_unavailability.dart';
import '../services/team_planning_service.dart';

/// Une fiche du planning d'équipe : « disparue » quand le serveur ne la
/// connaît plus (supprimée ici ou ailleurs).
mixin GoneAware<T> on AsyncViewModel<T> {
  bool _gone = false;

  bool get gone => _gone;

  @protected
  Future<T> readOrMarkGone(Future<T> Function() read) async {
    try {
      final item = await read();
      _gone = false;
      return item;
    } on ApiException catch (error) {
      if (error.isNotFound) _gone = true;
      rethrow;
    }
  }

  @protected
  void markGone() {
    _gone = true;
    notifySafely();
  }
}

class TeamServiceViewModel(
  final TeamPlanningService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<TeamService>
    with IdempotentWrites<TeamService>, GoneAware<TeamService> {
  @override
  Future<TeamService> fetch() =>
      readOrMarkGone(() => _service.service(organization, id));

  Future<WriteResult> publish() async {
    final result = await write('publish', (_) async {
      await _service.publishService(organization, id);
    });
    if (result is WriteDone || _isStale(result)) await load();
    return result;
  }

  Future<WriteResult> delete() async {
    final result = await write('delete', (_) async {
      await _service.deleteService(organization, id);
    });
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 404)) {
      markGone();
    }
    return result;
  }
}

class TeamAssignmentViewModel(
  final TeamPlanningService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<TeamAssignment>
    with IdempotentWrites<TeamAssignment>, GoneAware<TeamAssignment> {
  @override
  Future<TeamAssignment> fetch() =>
      readOrMarkGone(() => _service.assignment(organization, id));

  Future<WriteResult> delete() async {
    final result = await write('delete', (_) async {
      await _service.deleteAssignment(organization, id);
    });
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 404)) {
      markGone();
    }
    return result;
  }
}

class TeamUnavailabilityViewModel(
  final TeamPlanningService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<TeamUnavailability>
    with IdempotentWrites<TeamUnavailability>, GoneAware<TeamUnavailability> {
  @override
  Future<TeamUnavailability> fetch() =>
      readOrMarkGone(() => _service.unavailability(organization, id));

  Future<WriteResult> approve() async {
    final result = await write('approve', (_) async {
      await _service.approveUnavailability(organization, id);
    });
    if (result is WriteDone || _isStale(result)) await load();
    return result;
  }

  Future<WriteResult> delete() async {
    final result = await write('delete', (_) async {
      await _service.deleteUnavailability(organization, id);
    });
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 404)) {
      markGone();
    }
    return result;
  }
}

bool _isStale(WriteResult result) =>
    result is WriteRefused && (result.status == 409 || result.status == 404);
