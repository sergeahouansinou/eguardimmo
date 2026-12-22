import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/services/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../../visits/listings/models/listing.dart';

class const ListingPhotosService(final ApiClient _api) {
  static const maxPerListing = 12;
  static const maxBytes = 5 * 1024 * 1024;

  Future<ListingPhoto> upload(
    String organization,
    String listingId, {
    required Uint8List bytes,
    required String name,
    required String mimeType,
  }) async => ListingPhoto.fromJson(
    Json.data(
      await _api.post(
        _base(organization, listingId),
        body: FormData.fromMap({
          'photo': MultipartFile.fromBytes(
            bytes,
            filename: name,
            contentType: DioMediaType.parse(mimeType),
          ),
        }),
      ),
      'photo',
    ),
  );

  Future<void> delete(
    String organization,
    String listingId,
    String photoId,
  ) async {
    await _api.delete(
      '${_base(organization, listingId)}/${PathIds.uuid(photoId)}',
    );
  }

  String _base(String organization, String listingId) =>
      '/org/${PathIds.segment(organization)}/listings/${PathIds.uuid(listingId)}/photos';
}
