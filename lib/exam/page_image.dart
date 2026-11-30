// Prepares a photographed or scanned answer page for upload (SPEC F5 step 2):
// Claude rejects images over 5 MB, and a phone photo is far sharper than
// handwriting needs. Pure Dart (no Flutter imports).

import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

const maxPageSide = 2000;
const maxPageBytes = 4 * 1024 * 1024;

/// A PDF is sent as is: at most 20 MB each, 25 MB for all pages of a request
/// (Claude's request limit is 32 MB, and base64 adds a third).
const maxPdfBytes = 20 * 1024 * 1024;
const maxRequestBytes = 25 * 1024 * 1024;

/// [bytes] as a JPEG whose longest side is at most [maxSide] and whose size is
/// at most [maxBytes]. A JPEG already within both limits is returned as is.
/// Throws [FormatException] if [bytes] is not an image.
Uint8List preparePageImage(
  Uint8List bytes, {
  int maxSide = maxPageSide,
  int maxBytes = maxPageBytes,
}) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw const FormatException('not an image');
  var image = img.bakeOrientation(decoded);
  final isJpeg = bytes.length > 2 && bytes[0] == 0xFF && bytes[1] == 0xD8;
  var side = max(image.width, image.height);
  if (isJpeg && side <= maxSide && bytes.length <= maxBytes) return bytes;
  if (side > maxSide) {
    image = img.copyResize(
      image,
      width: image.width >= image.height ? maxSide : null,
      height: image.height > image.width ? maxSide : null,
    );
  }
  var out = img.encodeJpg(image, quality: 85);
  // Noisy photos can stay large at q85: shrink until they fit.
  while (out.length > maxBytes) {
    side = (max(image.width, image.height) * 0.8).round();
    image = img.copyResize(
      image,
      width: image.width >= image.height ? side : null,
      height: image.height > image.width ? side : null,
    );
    out = img.encodeJpg(image, quality: 85);
  }
  return out;
}
