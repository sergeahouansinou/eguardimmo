import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:eguardimmo/core/documents/pdf_renderer.dart';
import 'package:eguardimmo/core/media/media_cache.dart';
import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/core/services/attachment_picker.dart';
import 'package:eguardimmo/core/services/file_sharer.dart';
import 'package:eguardimmo/core/services/payment_sheet.dart';
import 'package:eguardimmo/core/services/phone_launcher.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/core/services/token_storage.dart';
import 'package:eguardimmo/core/services/url_opener.dart';
import 'package:eguardimmo/core/utils/image_header.dart';
import 'package:eguardimmo/features/auth/models/social_credential.dart';
import 'package:eguardimmo/features/auth/services/social_sign_in.dart';

class MemoryTokenStorage([var String? token]) implements TokenStorage {
  @override
  Future<void> clear() async => token = null;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String value) async => token = value;
}

class const RecordedCall(
  final String method,
  final String path, {
  final Object? body,
  final Map<String, Object?>? query,
  final Map<String, String>? headers,
  final bool authenticated = true,
}) {}

typedef FakeHandler = Object? Function(RecordedCall call);

/// Faux ApiClient : le handler renvoie la charge utile JSON attendue, ou un
/// ApiException à lever. Les fixtures doivent reproduire exactement la réponse
/// du vrai endpoint.
class FakeApiClient(var FakeHandler handler, {MemoryTokenStorage? storage})
    extends ApiClient {
  this
    : _storage = storage ?? MemoryTokenStorage(),
      super(
        baseUrl: 'http://fake.test',
        tokenStorage: storage ?? MemoryTokenStorage(),
        requireHttps: false,
      );

  final MemoryTokenStorage _storage;

  final List<RecordedCall> calls = [];

  Future<Object?> _answer(RecordedCall call) async {
    calls.add(call);
    final result = handler(call);
    if (result is ApiException) {
      if (result.isUnauthorized &&
          call.authenticated &&
          await _storage.read() != null) {
        await _storage.clear();
        onSessionExpired?.call();
      }
      throw result;
    }
    return result;
  }

  @override
  Future<Object?> get(
    String path, {
    Map<String, Object?>? query,
    CancelToken? cancelToken,
  }) => _answer(RecordedCall('GET', path, query: query));

  @override
  Future<Object?> post(
    String path, {
    Object? body,
    bool authenticated = true,
    Map<String, String>? headers,
  }) => _answer(
    RecordedCall(
      'POST',
      path,
      body: body,
      headers: headers,
      authenticated: authenticated,
    ),
  );

  @override
  Future<Object?> put(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) => _answer(RecordedCall('PUT', path, body: body, headers: headers));

  @override
  Future<Object?> patch(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) => _answer(RecordedCall('PATCH', path, body: body, headers: headers));

  @override
  Future<Uint8List> download(
    String path, {
    int maxBytes = ApiClient.defaultMaxDownloadBytes,
    Set<String>? allowedContentTypes = ApiClient.imageContentTypes,
  }) async {
    final result = await _answer(
      RecordedCall('DOWNLOAD', path, body: allowedContentTypes),
    );
    if (result is Uint8List) return result;
    throw StateError('Le handler doit renvoyer des octets pour $path');
  }

  @override
  Future<DownloadedFile> fetchFile(
    String path, {
    int maxBytes = ApiClient.defaultMaxDownloadBytes,
    Set<String>? allowedContentTypes = ApiClient.imageContentTypes,
  }) async {
    final bytes = await download(
      path,
      maxBytes: maxBytes,
      allowedContentTypes: allowedContentTypes,
    );
    final isPdf =
        bytes.length > 4 && String.fromCharCodes(bytes.take(4)) == '%PDF';
    return DownloadedFile(
      bytes: bytes,
      contentType: isPdf
          ? 'application/pdf'
          : ImageHeaders.parse(bytes)?.format.mimeType ??
                'application/octet-stream',
    );
  }

  @override
  Future<Object?> delete(String path) => _answer(RecordedCall('DELETE', path));
}

ApiException networkFailure() => const ApiException(
  statusCode: null,
  message: 'Connexion impossible. Vérifiez votre réseau et réessayez.',
);

ApiException problem(
  int status,
  String code,
  String detail, {
  Map<String, List<String>> fieldErrors = const {},
}) => ApiException(
  statusCode: status,
  message: detail,
  code: code,
  fieldErrors: fieldErrors,
);

class const SharedFile(
  final Uint8List bytes,
  final String fileName,
  final String mimeType,
);

/// Feuille de partage simulée : enregistre chaque fichier remis au système.
class FakeFileSharer() extends FileSharer {
  final List<SharedFile> shared = [];

  @override
  Future<void> share(
    Uint8List bytes, {
    required String fileName,
    required String mimeType,
    Rect? origin,
  }) async => shared.add(SharedFile(bytes, fileName, mimeType));
}

/// Ouverture de liens simulée : enregistre chaque URL, répond [opens].
class FakeUrlOpener({var bool opens = true}) extends UrlOpener {
  final List<Uri> opened = [];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return opens;
  }

  @override
  Future<bool> openAuthenticator(Uri uri) async {
    opened.add(uri);
    return opens;
  }
}

/// Appels téléphoniques simulés : enregistre chaque numéro, répond [opens].
class FakePhoneLauncher({var bool opens = true}) extends PhoneLauncher {
  final List<String> called = [];

  @override
  Future<bool> call(String phone) async {
    called.add(phone);
    return opens;
  }
}

class FakePaymentSheet({
  var PaymentSheetOutcome outcome = const PaymentSheetCompleted(),
}) extends PaymentSheet {
  final List<PaymentSheetRequest> presented = [];

  @override
  Future<PaymentSheetOutcome> present(PaymentSheetRequest request) async {
    presented.add(request);
    return outcome;
  }
}

class FakePhotoPicker([var PickedPhoto? next]) implements PhotoPicker {
  final List<PhotoSource> sources = [];

  @override
  Future<PickedPhoto?> pick(
    PhotoSource source, {
    double maxDimension = PhotoPicker.maxDimension,
  }) async {
    sources.add(source);
    return next;
  }
}

/// En-tête PNG minimal (signature + IHDR) : assez pour être reconnu par
/// ImageHeaders, sans être une image décodable.
Uint8List pngHeader({int width = 640, int height = 480}) {
  final bytes = ByteData(33);
  const signature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  for (var i = 0; i < signature.length; i++) {
    bytes.setUint8(i, signature[i]);
  }
  bytes.setUint32(8, 13);
  for (var i = 0; i < 4; i++) {
    bytes.setUint8(12 + i, 'IHDR'.codeUnitAt(i));
  }
  bytes.setUint32(16, width);
  bytes.setUint32(20, height);
  return bytes.buffer.asUint8List();
}

/// PNG 1×1 réellement décodable.
final Uint8List tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNgYGD4DwABBAEAXd8mNgAAAABJRU5ErkJggg==',
);

/// Cache sans disque : un test de widget ne peut pas attendre un vrai fichier.
class MemoryMediaCache({super.memoryLimitBytes}) extends MediaCache {
  MemoryMediaCache.limited({required int memoryLimitBytes})
    : this(memoryLimitBytes: memoryLimitBytes);

  @override
  Future<Uint8List?> read(String key) async => peek(key);

  @override
  Future<void> write(String key, Uint8List bytes, {bool toDisk = true}) =>
      super.write(key, bytes, toDisk: false);

  @override
  Future<void> clear() async => clearMemory();

  @override
  Future<void> remove(String key) async {}
}

/// Sélecteur de pièces jointes simulé : renvoie [next] à chaque choix.
class FakeAttachmentPicker([var List<PickedAttachment> next = const []])
    implements AttachmentPicker {
  int calls = 0;

  @override
  Future<List<PickedAttachment>> pick({
    Set<String> extensions = const {},
  }) async {
    calls += 1;
    return next;
  }
}

/// Connexion native simulée : [available] la fournisseurs proposés, [result]
/// la réponse (null : annulation), [failure] une panne.
class FakeSocialSignIn({
  final Set<SocialProvider> available = const {},
  final SocialCredential? result,
  final SocialSignInFailure? failure,
}) implements SocialSignIn {
  final List<SocialProvider> requested = [];

  @override
  bool isAvailable(SocialProvider provider) => available.contains(provider);

  @override
  Future<SocialCredential?> authenticate(SocialProvider provider) async {
    requested.add(provider);
    if (failure != null) throw failure!;
    return result;
  }
}

class FakePdfRenderer({final int pages = 3}) extends PdfRenderer {
  final List<int> rendered = [];
  int closed = 0;

  @override
  Future<PdfFile> open(Uint8List bytes) async => PdfFile(
    path: '/fake.pdf',
    pageCount: pages,
    pageSizes: List.filled(pages, const Size(595, 842)),
  );

  @override
  Future<Uint8List> renderPage(
    PdfFile pdf,
    int page, {
    required int width,
  }) async {
    rendered.add(page);
    return tinyPng;
  }

  @override
  Future<void> close(PdfFile pdf) async => closed++;
}
