import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

/// A photo that takes no more memory than its size on the screen needs
class PhotoImage extends StatelessWidget {
  const PhotoImage(
    this.bytes, {
    super.key,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    // The photos are never taller than wide so their height covers both sides
    final double side =
        math.max(width, height) * MediaQuery.devicePixelRatioOf(context);
    return Image.memory(
      bytes,
      width: width,
      height: height,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      cacheHeight: side.isFinite ? side.ceil() : null,
    );
  }
}
