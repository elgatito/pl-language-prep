import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pl_test_prep/exam/page_image.dart';

Uint8List png(int w, int h, {bool noise = false}) {
  final im = img.Image(width: w, height: h);
  final r = Random(1);
  for (final px in im) {
    px
      ..r = noise ? r.nextInt(256) : 200
      ..g = noise ? r.nextInt(256) : 200
      ..b = noise ? r.nextInt(256) : 200;
  }
  return img.encodePng(im);
}

void main() {
  test('a large image is scaled to 2000 px on its longest side, as JPEG', () {
    final out = preparePageImage(png(3000, 1500));
    final im = img.decodeJpg(out)!;
    expect((im.width, im.height), (2000, 1000));
    final tall = img.decodeJpg(preparePageImage(png(1000, 2500)))!;
    expect((tall.width, tall.height), (800, 2000));
  });

  test('a small image becomes a JPEG at the same size', () {
    final im = img.decodeJpg(preparePageImage(png(400, 300)))!;
    expect((im.width, im.height), (400, 300));
  });

  test('a JPEG within both limits is returned untouched', () {
    final jpg = img.encodeJpg(img.Image(width: 300, height: 200), quality: 85);
    expect(preparePageImage(jpg), same(jpg));
  });

  test('an image over the byte limit shrinks until it fits', () {
    final big = png(1200, 1200, noise: true);
    const limit = 150 * 1024;
    final out = preparePageImage(big, maxBytes: limit);
    expect(out.length, lessThanOrEqualTo(limit));
    expect(max(img.decodeJpg(out)!.width, 1), lessThan(1200));
  });

  test('bytes that are not an image are rejected', () {
    expect(
      () => preparePageImage(Uint8List.fromList([1, 2, 3])),
      throwsFormatException,
    );
  });
}
