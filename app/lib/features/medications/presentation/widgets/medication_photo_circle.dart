import 'package:app/core/media/photo_viewer.dart';
import 'package:app/core/media/photo_ref.dart';
import 'package:app/core/media/photo_builder.dart';
import 'package:app/core/media/photo_image.dart';

import 'dart:typed_data';

import 'package:app/core/localization/spoken_arabic.dart';
import 'package:app/core/media/photo_crop_page.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class MedicationPhotoCircle extends StatelessWidget {
  const MedicationPhotoCircle({
    super.key,
    required this.circleId,
    required this.planId,
    required this.size,
    required this.fallback,
  });

  final String circleId;
  final String planId;
  final double size;
  final Widget fallback;

  @override
  Widget build(BuildContext context) => PhotoBuilder(
    photo: MedicationPhoto(circleId, planId),
    builder: (BuildContext context, Uint8List? bytes) => bytes == null
        ? fallback
        : GestureDetector(
            onTap: () => openPhotoViewer(context, bytes),
            child: Semantics(
              button: true,
              label: spoken(context.tr('photos.enlarge')),
              child: ClipOval(
                child: PhotoImage(bytes, width: size, height: size),
              ),
            ),
          ),
  );
}

class MedicationPhotoImage extends StatelessWidget {
  const MedicationPhotoImage({
    super.key,
    required this.bytes,
    required this.height,
    this.width = double.infinity,
    this.radius = AppRadius.m,
  });

  final Uint8List bytes;
  final double height;
  final double width;
  final double radius;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => openPhotoViewer(context, bytes),
    child: Semantics(
      button: true,
      label: spoken(context.tr('photos.enlarge')),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: PhotoImage(bytes, width: width, height: height),
      ),
    ),
  );
}
