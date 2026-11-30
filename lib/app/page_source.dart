import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// A picked page: an image or a PDF, as bytes.
typedef PickedPage = ({String name, Uint8List bytes});

/// Where answer pages come from: the camera on phones, image or PDF files on
/// the desktop. Overridden in tests.
class PageSource {
  const PageSource();

  bool get hasCamera => Platform.isAndroid || Platform.isIOS;

  /// Same limits as the downscale step, so most photos need no re-encoding.
  Future<List<PickedPage>> camera() async {
    final x = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 2000,
      imageQuality: 85,
    );
    return [if (x != null) (name: x.name, bytes: await x.readAsBytes())];
  }

  Future<List<PickedPage>> files() async {
    if (hasCamera) {
      return [
        for (final x in await ImagePicker().pickMultiImage(
          maxWidth: 2000,
          imageQuality: 85,
        ))
          (name: x.name, bytes: await x.readAsBytes()),
      ];
    }
    return [
      for (final f in await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
      ))
        if (f.path != null)
          (name: f.name, bytes: await File(f.path!).readAsBytes()),
    ];
  }
}

final pageSourceProvider = Provider((ref) => const PageSource());
