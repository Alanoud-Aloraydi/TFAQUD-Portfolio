import 'dart:typed_data';

import 'package:app/core/media/photo_encoder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart';

RgbaPixels _halves(int width, int height) {
  final Uint8List rgba = Uint8List(width * height * 4);
  for (int i = 0; i < width * height; i++) {
    final bool left = i % width < width ~/ 2;
    rgba.setAll(
      i * 4,
      left ? <int>[200, 30, 30, 255] : <int>[30, 30, 200, 255],
    );
  }
  return (rgba: rgba, width: width, height: height);
}

void main() {
  test('a photo becomes a whole JPEG with the same picture', () {
    final Uint8List jpeg = encodePhoto(_halves(96, 72));

    expect(jpeg.sublist(0, 3), <int>[0xff, 0xd8, 0xff]);
    expect(jpeg.sublist(jpeg.length - 2), <int>[0xff, 0xd9]);
    final Image back = decodeJpg(jpeg)!;
    expect((back.width, back.height), (96, 72));
    expect(back.getPixel(10, 10).r, closeTo(200, 12));
    expect(back.getPixel(80, 60).b, closeTo(200, 12));
  });

  test('pixels that start inside a larger list are read from there', () {
    final RgbaPixels whole = _halves(64, 64);
    final Uint8List padded = Uint8List(8 + whole.rgba.length)
      ..setAll(8, whole.rgba);

    final Uint8List jpeg = encodePhoto((
      rgba: Uint8List.sublistView(padded, 8),
      width: 64,
      height: 64,
    ));

    expect(jpeg, encodePhoto(whole));
  });
}
