import 'dart:io';
import 'dart:typed_data';

import 'package:eguardimmo/core/services/attachment_picker.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/core/services/picker_copies.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

final class _DiskFile(final File file, {final bool broken = false})
    extends PlatformFile {
  @override
  String get name => file.uri.pathSegments.last;

  @override
  Uri get uri => file.uri;

  @override
  Never get xFile => throw UnimplementedError();

  @override
  int? lengthSync() => file.lengthSync();

  @override
  Future<int?> length() async => file.lengthSync();

  @override
  Future<Uint8List> readAsBytes() async {
    if (broken) throw const FileSystemException('illisible');
    return file.readAsBytesSync();
  }

  @override
  Stream<Uint8List> readAsByteStream() => file.openRead().cast<Uint8List>();
}

class _FakeImagePicker(final XFile? next) extends Fake implements ImagePicker {
  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async => next;
}

class _BrokenXFile(super.path) extends XFile {
  @override
  Future<Uint8List> readAsBytes() async =>
      throw const FileSystemException('illisible');
}

void main() {
  late Directory root;
  late Directory sandbox;
  late Directory outside;
  var pluginClears = 0;
  final previous = PickerCopies.instance;

  File write(Directory folder, String name) => File('${folder.path}/$name')
    ..createSync(recursive: true)
    ..writeAsBytesSync([1, 2, 3]);

  setUp(() {
    root = Directory.systemTemp.createTempSync('copies');
    sandbox = Directory('${root.path}/sandbox')..createSync();
    outside = Directory('${root.path}/original')..createSync();
    pluginClears = 0;
    PickerCopies.instance = PickerCopies(
      directories: () async => [sandbox],
      clearPlugin: () async => pluginClears += 1,
    );
  });

  tearDown(() {
    PickerCopies.instance = previous;
    root.deleteSync(recursive: true);
  });

  test('efface la copie du bac à sable, jamais l’original', () async {
    final copy = write(sandbox, 'sous/bail.pdf');
    final original = write(outside, 'bail.pdf');
    Link('${sandbox.path}/lien').createSync(outside.path);

    await PickerCopies.instance.release([
      copy.path,
      original.path,
      '${sandbox.path}/../original/bail.pdf',
      '${sandbox.path}/lien/bail.pdf',
      null,
    ]);

    expect(copy.existsSync(), isFalse);
    expect(original.existsSync(), isTrue);
    expect(pluginClears, 1);
  });

  test('purge les copies des sélecteurs et rien d’autre', () async {
    final copies = [
      write(sandbox, 'file_picker/1/a.pdf'),
      write(sandbox, 'flutter_file_picker/1/a.pdf'),
      write(sandbox, '4f1c2a9e-1b2c-4d5e-8f90-0123456789ab/photo.jpg'),
      write(sandbox, 'scaled_photo.jpg'),
      write(sandbox, 'image_picker_ABC.jpg'),
    ];
    final other = write(sandbox, 'medias/image');

    await PickerCopies.instance.purge();

    expect([for (final file in copies) file.existsSync()], everyElement(false));
    expect(other.existsSync(), isTrue);
  });

  test('un échec du greffon n’empêche pas la purge', () async {
    final copy = write(sandbox, 'scaled_photo.jpg');
    await PickerCopies(
      directories: () async => [sandbox],
      clearPlugin: () async => throw UnimplementedError(),
    ).purge();
    expect(copy.existsSync(), isFalse);
  });

  test('pièces jointes : lues puis effacées', () async {
    final copy = write(sandbox, 'bail.pdf');
    final picked = await AttachmentPicker(pick: (_) async => [_DiskFile(copy)])
        .pick();
    expect(picked.single.bytes, [1, 2, 3]);
    expect(copy.existsSync(), isFalse);
  });

  test('pièces jointes : effacées même si la lecture échoue', () async {
    final first = write(sandbox, 'un.pdf');
    final second = write(sandbox, 'deux.pdf');
    final picker = AttachmentPicker(
      pick: (_) async => [_DiskFile(first, broken: true), _DiskFile(second)],
    );
    await expectLater(picker.pick(), throwsA(isA<FileSystemException>()));
    expect(first.existsSync(), isFalse);
    expect(second.existsSync(), isFalse);
  });

  test('photo : lue puis effacée', () async {
    final copy = write(sandbox, 'photo.jpg');
    final picked = await PhotoPicker(picker: _FakeImagePicker(XFile(copy.path)))
        .pick(PhotoSource.gallery);
    expect(picked!.bytes, [1, 2, 3]);
    expect(copy.existsSync(), isFalse);
  });

  test('photo : effacée même si la lecture échoue', () async {
    final copy = write(sandbox, 'photo.jpg');
    final picker = PhotoPicker(
      picker: _FakeImagePicker(_BrokenXFile(copy.path)),
    );
    await expectLater(
      picker.pick(PhotoSource.camera),
      throwsA(isA<FileSystemException>()),
    );
    expect(copy.existsSync(), isFalse);
  });
}
