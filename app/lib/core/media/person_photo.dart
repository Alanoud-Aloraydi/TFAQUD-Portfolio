import 'package:app/core/media/photo_repository.dart';
import 'package:app/core/media/photo_edit_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:app/core/media/photo_ref.dart';
import 'package:app/core/media/avatar_codes.dart';
import 'package:app/core/media/person_photo_editor.dart';
import 'package:app/core/media/private_photo.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/widgets/overlays/glass_menu_route.dart';
import 'package:flutter/material.dart';

export 'package:app/core/media/avatar_codes.dart';

class PersonPhoto extends StatelessWidget {
  const PersonPhoto({
    super.key,
    required this.name,
    required this.photo,
    required this.size,
    this.avatarCode,
  });

  final String name;
  final PhotoRef? photo;
  final String? avatarCode;

  final double size;

  @override
  Widget build(BuildContext context) {
    final code = avatarCode;
    final photoWidth = size;
    final fallback = ClipOval(
      child: code != null && avatarCodes.contains(code)
          ? Image.asset(
              'assets/avatars/$code.png',
              width: photoWidth,
              height: size,
              fit: BoxFit.cover,
            )
          : Container(
              width: photoWidth,
              height: size,
              alignment: Alignment.center,
              color: AppSemanticColors.selectedSurface,
              child: Text(
                name.trim().isEmpty ? '؟' : name.trim().characters.first,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
    );
    final PhotoRef? photo = this.photo;
    if (photo == null) return fallback;
    return ClipOval(
      child: PrivatePhoto(
        photo: photo,
        height: size,
        width: photoWidth,
        radius: size / 2,
        openViewer: false,
        fallback: fallback,
      ),
    );
  }
}

Future<void> showPersonPhotoSheet(
  BuildContext context, {
  required String title,
  required String name,
  required PhotoRef photo,
  String? avatarCode,
  bool frontCamera = false,
  VoidCallback? onSaved,
}) => showGlassSheet<void>(
  context,
  title: title,
  builder: (_) => BlocProvider<PhotoEditCubit>(
    create: (_) =>
        PhotoEditCubit(context.read<PhotoRepository>(), savedCode: avatarCode),
    child: PersonPhotoEditor(
      title: title,
      name: name,
      photo: photo,
      avatarCode: avatarCode,
      frontCamera: frontCamera,
      onSaved: onSaved,
    ),
  ),
);
