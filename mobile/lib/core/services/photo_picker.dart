import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import 'picker_copies.dart';

enum PhotoSource() {
  camera,
  gallery,
}

typedef PickedPhoto = ({Uint8List bytes, String name});

/// Choix d'une photo à envoyer : l'image est réduite et recompressée sur
/// l'appareil avant tout envoi. Null quand la personne annule.
class PhotoPicker({final ImagePicker? _picker}) {
  static const maxDimension = 2048.0;
  static const quality = 82;

  Future<PickedPhoto?> pick(
    PhotoSource source, {
    double maxDimension = PhotoPicker.maxDimension,
  }) async {
    XFile? file;
    try {
      file = await (_picker ?? ImagePicker()).pickImage(
        source: switch (source) {
          PhotoSource.camera => ImageSource.camera,
          PhotoSource.gallery => ImageSource.gallery,
        },
        maxWidth: maxDimension,
        maxHeight: maxDimension,
        imageQuality: quality,
        requestFullMetadata: false,
      );
      if (file == null) return null;
      return (bytes: await file.readAsBytes(), name: file.name);
    } finally {
      await PickerCopies.instance.release([file?.path]);
    }
  }
}
