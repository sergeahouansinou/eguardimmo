import '../../../../core/state/async_view_model.dart';
import '../models/register_contact.dart';
import '../models/register_document.dart';
import '../models/register_insurance.dart';
import '../models/register_notice.dart';
import '../models/register_page.dart';
import '../services/register_service.dart';
import 'register_list_viewmodel.dart';

class RegisterContactsViewModel(
  final RegisterService _service,
  final String organization, {
  super.logger,
}) extends RegisterListViewModel<RegisterContact> {
  this : super(forbiddenMessage: 'Votre rôle ne donne pas accès à l’annuaire.');

  bool _archived = false;

  bool get archived => _archived;

  @override
  Future<RegisterPage<RegisterContact>> loadPage(int page) =>
      _service.contacts(organization, page: page, archived: _archived);

  Future<void> showArchived({required bool archived}) {
    if (archived == _archived) return Future.value();
    _archived = archived;
    return load(keepPrevious: false);
  }
}

class RegisterInsurancesViewModel(
  final RegisterService _service,
  final String organization, {
  super.logger,
}) extends RegisterListViewModel<RegisterInsurance> {
  this
    : super(
        forbiddenMessage: 'Le suivi des assurances est réservé aux propriétaires, administrateurs et gestionnaires de l’agence.',
      );

  @override
  Future<RegisterPage<RegisterInsurance>> loadPage(int page) =>
      _service.insurances(organization, page: page);
}

class RegisterInsuranceSummaryViewModel(
  final RegisterService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<RegisterInsuranceSummary> {
  @override
  Future<RegisterInsuranceSummary> fetch() =>
      _service.insuranceSummary(organization);
}

class RegisterNoticesViewModel(
  final RegisterService _service,
  final String organization, {
  super.logger,
}) extends RegisterListViewModel<RegisterNotice> {
  this
    : super(
        forbiddenMessage: 'Le suivi des préavis est réservé aux propriétaires, administrateurs et gestionnaires de l’agence.',
      );

  @override
  Future<RegisterPage<RegisterNotice>> loadPage(int page) =>
      _service.notices(organization, page: page);
}

class RegisterDocumentsViewModel(
  final RegisterService _service,
  final String organization, {
  super.logger,
}) extends RegisterListViewModel<RegisterDocument> {
  this
    : super(forbiddenMessage: 'Votre rôle ne donne pas accès aux documents.');

  bool _archived = false;

  bool get archived => _archived;

  @override
  Future<RegisterPage<RegisterDocument>> loadPage(int page) =>
      _service.documents(organization, page: page, archived: _archived);

  Future<void> showArchived({required bool archived}) {
    if (archived == _archived) return Future.value();
    _archived = archived;
    return load(keepPrevious: false);
  }
}
