import 'package:app/core/media/photo_builder.dart';
import 'package:app/core/media/photo_image.dart';
import 'package:app/core/media/photo_ref.dart';
import 'package:app/core/media/photo_viewer.dart';
import 'package:app/core/localization/spoken_arabic.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class PrivatePhoto extends StatelessWidget {
  const PrivatePhoto({
    super.key,
    required this.photo,
    required this.height,
    required this.fallback,
    this.width = double.infinity,
    this.radius = AppRadius.m,
    this.openViewer = true,
  });

  final PhotoRef photo;
  final double width;
  final double height;
  final double radius;
  final Widget fallback;
  final bool openViewer;

  @override
  Widget build(BuildContext context) => PhotoBuilder(
    photo: photo,
    builder: (context, bytes) {
      if (bytes == null || bytes.isEmpty) return fallback;
      final image = ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: PhotoImage(bytes, width: width, height: height),
      );
      if (!openViewer) return image;
      return GestureDetector(
        onTap: () => openPhotoViewer(context, bytes),
        child: Semantics(
          button: true,
          label: spoken(context.tr('photos.enlarge')),
          child: image,
        ),
      );
    },
  );
}
