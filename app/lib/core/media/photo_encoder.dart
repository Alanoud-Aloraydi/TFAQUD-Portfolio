import 'dart:typed_data';

import 'package:image/image.dart';

typedef RgbaPixels = ({Uint8List rgba, int width, int height});

const int _photoQuality = 85;

Uint8List encodePhoto(RgbaPixels pixels) => encodeJpg(
  Image.fromBytes(
    width: pixels.width,
    height: pixels.height,
    bytes: pixels.rgba.buffer,
    bytesOffset: pixels.rgba.offsetInBytes,
    numChannels: 4,
  ),
  quality: _photoQuality,
);
