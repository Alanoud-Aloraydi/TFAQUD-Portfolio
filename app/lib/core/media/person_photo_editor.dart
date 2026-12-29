import 'package:app/core/media/photo_edit_cubit.dart';
import 'package:app/core/media/photo_ref.dart';

import 'package:app/core/media/avatar_codes.dart';
import 'package:app/core/media/person_photo_preview.dart';
import 'package:app/core/media/photo_picking.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_motion.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/feedback/app_toast.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PersonPhotoEditor extends StatelessWidget {
  const PersonPhotoEditor({
    super.key,
    required this.title,
    required this.name,
    required this.photo,
    required this.avatarCode,
    required this.frontCamera,
    required this.onSaved,
  });

  final String title;
  final String name;
  final PhotoRef photo;
  final String? avatarCode;
  final bool frontCamera;
  final VoidCallback? onSaved;

  Future<void> _choose(BuildContext context) async {
    final PhotoEditCubit edit = context.read<PhotoEditCubit>();
    final bool canRemove = await edit.hasAny(photo);
    if (!context.mounted) return;
    final PhotoChoice? choice = await choosePhoto(
      context,
      title: title,
      canRemove: canRemove,
      circle: true,
      frontCamera: frontCamera,
    );
    if (choice != null && context.mounted) edit.use(choice.bytes);
  }

  Future<void> _save(BuildContext context) async {
    final bool saved = await context.read<PhotoEditCubit>().save(photo);
    if (saved) onSaved?.call();
    if (!context.mounted) return;
    if (saved) {
      Navigator.pop(context);
    } else {
      AppToast.show(context, 'photos.save_failed', kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final PhotoEditState edit = context.watch<PhotoEditCubit>().state;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PhotoVisibilityNote(frontCamera: frontCamera),
        const SizedBox(height: AppSpacing.md),
        PersonPhotoPreview(
          name: name,
          photo: photo,
          avatarCode: avatarCode,
          selected: edit.picked,
          removed: edit.removed,
          code: edit.avatarCode,
          onTap: () => _choose(context),
        ),
        const SizedBox(height: AppSpacing.lg),
        const AvatarChoicesLabel(),
        const SizedBox(height: AppSpacing.md),
        AvatarChoiceGrid(
          chosen: edit.picked == null ? edit.avatarCode : null,
          onChosen: context.read<PhotoEditCubit>().chooseAvatar,
        ),
        const SizedBox(height: AppSpacing.md),
        FilledButton(
          onPressed: edit.saving ? null : () => _save(context),
          style: FilledButton.styleFrom(
            backgroundColor: AppSemanticColors.textPrimary,
            foregroundColor: AppSemanticColors.surfaceContent,
          ),
          child: Text(context.tr('account.save')),
        ),
      ],
    );
  }
}

class AvatarChoicesLabel extends StatelessWidget {
  const AvatarChoicesLabel({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          context.tr('photos.choose_character'),
          style: Theme.of(context).textTheme.labelSmall,
        ),
        const SizedBox(width: AppSpacing.sm),
        const Expanded(child: Divider()),
      ],
    );
  }
}

class AvatarChoiceGrid extends StatelessWidget {
  const AvatarChoiceGrid({
    super.key,
    required this.chosen,
    required this.onChosen,
  });

  final String? chosen;
  final ValueChanged<String> onChosen;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: avatarCodes.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisExtent: 72,
      ),
      itemBuilder: (context, index) {
        final code = avatarCodes[index];
        return Center(
          child: GestureDetector(
            onTap: () => onChosen(code),
            child: AnimatedContainer(
              duration: AppMotion.fieldFeedback,
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: chosen == code
                    ? Border.all(
                        color: AppSemanticColors.actionPrimary,
                        width: 2,
                      )
                    : null,
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/avatars/$code.png',
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class PhotoVisibilityNote extends StatelessWidget {
  const PhotoVisibilityNote({super.key, required this.frontCamera});

  final bool frontCamera;

  @override
  Widget build(BuildContext context) {
    return Text(
      context.tr(
        frontCamera ? 'photos.account_visibility' : 'photos.patient_visibility',
      ),
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall,
    );
  }
}
