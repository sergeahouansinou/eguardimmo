import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../subscription/models/billing_subscription.dart';
import '../../subscription/services/subscription_service.dart';
import '../../team/services/team_service.dart';
import '../models/offer_summary.dart';

class SettingsOfferViewModel(
  final TeamService _team,
  final SubscriptionService _subscription,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<OfferSummary> {
  @override
  Future<OfferSummary> fetch() async {
    final (owner, subscription) = await (_owner(), _plan()).wait;
    return OfferSummary(owner: owner, subscription: subscription);
  }

  Future<Lookup<String>> _owner() async {
    try {
      final roster = await _team.roster(organization);
      final owner = roster.members
          .where((member) => member.isOwner)
          .firstOrNull;
      return owner == null ? const Absent() : Found(owner.fullName);
    } on ApiException catch (error) {
      logger.warning('Titulaire introuvable', error: error);
      return const Unavailable();
    }
  }

  Future<Lookup<BillingSubscription>> _plan() async {
    try {
      return Found(await _subscription.subscription(organization));
    } on ApiException catch (error) {
      if (error.isNotFound && error.code == SubscriptionService.notFoundCode) {
        return const Absent();
      }
      logger.warning('Abonnement introuvable', error: error);
      return const Unavailable();
    }
  }
}
