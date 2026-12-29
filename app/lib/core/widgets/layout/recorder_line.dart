import 'package:app/core/media/photo_ref.dart';
import 'package:app/core/media/person_photo.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:flutter/material.dart';

class RecorderLine extends StatelessWidget {
  const RecorderLine({
    super.key,
    required this.name,
    required this.photo,
    this.avatarCode,
    this.large = false,
  });

  final String name;
  final PhotoRef? photo;
  final String? avatarCode;
  final bool large;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xs),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        PersonPhoto(
          name: name,
          photo: photo,
          avatarCode: avatarCode,
          size: large ? AppSizes.icon : AppSizes.iconSmall,
        ),
        const SizedBox(width: AppSpacing.tight),
        Flexible(
          child: Text(
            name,
            style: large
                ? Theme.of(context).textTheme.bodyMedium
                : Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    ),
  );
}
