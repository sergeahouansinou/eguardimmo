import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Fichier choisi dans le sélecteur du système : `declaredSize` permet de
/// simuler un fichier trop gros sans le charger.
final class FakePlatformFile(
  @override final String name,
  final Uint8List bytes, {
  final int? declaredSize,
}) extends PlatformFile {
  bool read = false;

  @override
  Uri get uri => Uri.parse('file:///tmp/$name');

  @override
  Never get xFile => throw UnimplementedError();

  @override
  int? lengthSync() => declaredSize ?? bytes.length;

  @override
  Future<int?> length() async => declaredSize ?? bytes.length;

  @override
  Future<Uint8List> readAsBytes() async {
    read = true;
    return bytes;
  }

  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(bytes);
}
