import 'package:flutter/foundation.dart';

import '../../../core/services/api_exception.dart';
import '../../../core/services/app_logger.dart';
import '../models/review.dart';
import '../services/marketplace_service.dart';

class ReviewFormViewModel(
  final MarketplaceService _service,
  final String ref, {
  final AppLogger _logger = const AppLogger(),
}) extends ChangeNotifier {
  static const commentMaxLength = 1000;
  static const labels = [
    '',
    'Mauvais',
    'Passable',
    'Correct',
    'Bon',
    'Excellent',
  ];
  static const _genericFailure =
      'Votre avis n’a pas pu être envoyé. Réessayez dans un instant.';

  int _rating = 0;
  bool _busy = false;
  bool _disposed = false;
  bool _missingRating = false;
  String? _error;
  ListingReview? _sent;

  int get rating => _rating;
  String get ratingLabel => labels[_rating];
  bool get busy => _busy;
  bool get missingRating => _missingRating;
  String? get error => _error;
  ListingReview? get sent => _sent;

  void rate(int stars) {
    _rating = stars.clamp(1, 5);
    _missingRating = false;
    notifyListeners();
  }

  Future<void> submit(String comment) async {
    if (_busy) return;
    if (_rating == 0) {
      _missingRating = true;
      notifyListeners();
      return;
    }
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      _sent = await _service.submitReview(
        ref,
        rating: _rating,
        comment: comment.trim(),
      );
    } on ApiException catch (error) {
      _error = error.isRateLimited && error.retryAfterSeconds != null
          ? '${error.message} Réessayez dans ${error.retryAfterSeconds} s.'
          : error.message;
    } on Exception catch (error, stack) {
      _logger.error('Envoi de l’avis impossible', error: error, stack: stack);
      _error = _genericFailure;
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
