import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/services/api_client.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_logger.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/agency_entry.dart';
import '../models/agency_kind.dart';
import '../models/legal_identity.dart';
import '../models/organization.dart';
import '../models/organization_snapshot.dart';
import '../models/public_listing.dart';

class const OrganizationService(
  final ApiClient _api, {
  final AppLogger _logger = const AppLogger(),
}) {
  static const legalIdentityMissingCode = 'legal_identity_not_found';

  Future<OrganizationSnapshot> snapshot(String organization) async {
    final base = _base(organization);
    final results = await Future.wait<Object?>([
      _api.get(base),
      _legalIdentity(base),
      _api.get('$base/roles'),
    ]);
    final legal = results[1];
    return OrganizationSnapshot(
      organization: _organization(results[0]),
      legalIdentity: legal == null
          ? null
          : LegalIdentity.fromJson(Json.data(legal, 'identité légale')),
      role: Json.string(Json.data(results[2], 'droits'), 'current_role'),
    );
  }

  /// Les organisations de la personne : `GET /me/profiles` filtré sur l'espace
  /// `organization`.
  Future<List<AgencyEntry>> agencies() async {
    final entries = Json.dataList(
      await _api.get('/me/profiles'),
      '/me/profiles',
    );
    final agencies = <AgencyEntry>[];
    for (final entry in entries) {
      final json = Json.object(entry, 'profil');
      if (Json.string(json, 'space') != 'organization') continue;
      final meta = Json.child(json, 'meta');
      final kind = AgencyKind.fromWire(Json.string(meta, 'kind'));
      if (kind == null) {
        _logger.warning('Organisation ignorée : type inconnu');
        continue;
      }
      agencies.add(
        AgencyEntry.fromProfile(
          label: Json.string(json, 'label'),
          meta: meta,
          kind: kind,
        ),
      );
    }
    return agencies;
  }

  /// `POST /organizations` : la personne en devient la titulaire (5 au plus).
  Future<Organization> create({
    required AgencyKind kind,
    required String name,
    required String country,
    required String firstName,
    required String lastName,
  }) async => _organization(
    await _api.post(
      '/organizations',
      body: {
        'kind': kind.wire,
        'name': name,
        'country': country,
        'first_name': firstName,
        'last_name': lastName,
      },
    ),
  );

  Future<Organization> updateTimezone(
    String organization,
    String timezone,
  ) async => _organization(
    await _api.patch(_base(organization), body: {'timezone': timezone}),
  );

  Future<Organization> requireTwoFactor(
    String organization,
    bool enabled,
  ) async => _organization(
    await _api.put(
      '${_base(organization)}/security',
      body: {'two_factor_required': enabled},
    ),
  );

  Future<Organization> uploadLogo(
    String organization,
    Uint8List bytes, {
    required String mimeType,
  }) async => _organization(
    await _api.post(
      '${_base(organization)}/logo',
      body: FormData.fromMap({
        'file': MultipartFile.fromBytes(
          bytes,
          filename: 'logo.${_extension(mimeType)}',
          contentType: DioMediaType.parse(mimeType),
        ),
      }),
    ),
  );

  Future<Organization> removeLogo(String organization) async =>
      _organization(await _api.delete('${_base(organization)}/logo'));

  Future<LegalIdentity> saveLegalIdentity(
    String organization,
    LegalIdentity identity,
  ) async => LegalIdentity.fromJson(
    Json.data(
      await _api.put(
        '${_base(organization)}/legal-identity',
        body: identity.toJson(),
      ),
      'identité légale',
    ),
  );

  Future<PublicListing> publicListing(String organization) async =>
      _listing(await _api.get('${_base(organization)}/public-profile'));

  Future<PublicListing> savePublicListing(
    String organization,
    PublicListing listing,
  ) async => _listing(
    await _api.put(
      '${_base(organization)}/public-profile',
      body: {
        'listed': listing.listed,
        'show_phone': listing.showPhone,
        'show_email': listing.showEmail,
      },
    ),
  );

  static PublicListing _listing(Object? body) =>
      PublicListing.fromJson(Json.data(body, 'fiche publique'));

  Future<Object?> _legalIdentity(String base) async {
    try {
      return await _api.get('$base/legal-identity');
    } on ApiException catch (error) {
      if (error.isNotFound && error.code == legalIdentityMissingCode) {
        return null;
      }
      rethrow;
    }
  }

  static String _base(String organization) =>
      '/org/${PathIds.segment(organization)}';

  static Organization _organization(Object? body) =>
      Organization.fromJson(Json.data(body, 'organisation'));

  static String _extension(String mimeType) => switch (mimeType) {
    'image/png' => 'png',
    'image/webp' => 'webp',
    _ => 'jpg',
  };
}
