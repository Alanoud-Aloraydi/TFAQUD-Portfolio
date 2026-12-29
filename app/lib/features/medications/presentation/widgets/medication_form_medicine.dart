import 'package:app/core/media/photo_builder.dart';
import 'package:app/core/media/photo_edit_cubit.dart';
import 'package:app/core/media/photo_ref.dart';

import 'dart:typed_data';

import 'package:app/core/localization/spoken_arabic.dart';
import 'package:app/core/media/photo_picking.dart';
import 'package:app/core/media/photo_crop_page.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/layout/inset_block.dart';
import 'package:app/core/widgets/layout/inset_group.dart';
import 'package:app/core/widgets/layout/inset_text_row.dart';
import 'package:app/features/medications/presentation/cubit/medication_form_data.dart';
import 'package:app/features/medications/presentation/widgets/medication_effective_chips.dart';
import 'package:app/features/medications/presentation/widgets/medication_photo_border.dart';
import 'package:app/features/medications/presentation/widgets/medication_strength_row.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MedicationFormMedicine extends StatelessWidget {
  const MedicationFormMedicine({
    super.key,
    required this.data,
    required this.circleId,
    required this.planId,
  });

  final MedicationFormData data;
  final String circleId;
  final String? planId;

  @override
  Widget build(BuildContext context) {
    final String? planId = this.planId;
    return MedicationBasicFields(
      data: data,
      issue: data.issue,
      onChanged: data.changed,
      photoField: MedicationPhotoField(
        photo: planId == null ? null : MedicationPhoto(circleId, planId),
        onChanged: () => data.refuse(null),
      ),
    );
  }
}

class MedicationPhotoField extends StatelessWidget {
  const MedicationPhotoField({
    super.key,
    required this.photo,
    required this.onChanged,
  });

  // Null until the medicine is saved
  final PhotoRef? photo;
  final VoidCallback onChanged;

  Future<void> _choose(BuildContext context, {required bool hasPhoto}) async {
    final PhotoEditCubit edit = context.read<PhotoEditCubit>();
    final PhotoChoice? choice = await choosePhoto(
      context,
      title: context.tr('photos.medication'),
      canRemove: hasPhoto,
    );
    if (choice == null || !context.mounted) return;
    edit.use(choice.bytes);
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final PhotoEditState edit = context.watch<PhotoEditCubit>().state;
    final PhotoRef? photo = this.photo;
    final Uint8List? picked = edit.picked;
    Widget target(Uint8List? bytes) => MedicationPhotoTarget(
      bytes: bytes,
      onTap: () => _choose(context, hasPhoto: bytes != null),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Text(
            context.tr('photos.medication'),
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ),
        if (picked != null || edit.removed || photo == null)
          target(picked)
        else
          PhotoBuilder(photo: photo, builder: (_, bytes) => target(bytes)),
      ],
    );
  }
}

class MedicationBasicFields extends StatelessWidget {
  const MedicationBasicFields({
    super.key,
    required this.data,
    required this.onChanged,
    this.photoField,
    this.issue,
  });

  final MedicationFormData data;
  final VoidCallback onChanged;
  final Widget? photoField;
  final MedicationFormIssue? issue;

  @override
  Widget build(BuildContext context) {
    return InsetGroup(
      header: context.tr('medications.basic_details'),
      children: <Widget>[
        if (photoField != null)
          InsetBlock(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: photoField,
            ),
          ),
        InsetTextRow(
          label: context.tr('medications.name'),
          hint: context.tr('medications.name_hint'),
          controller: data.name,
          focusNode: data.nameFocus,
          errorText: issue?.field == MedicationFormField.name
              ? context.tr('common.field_required')
              : null,
          maxLength: 50,
          onChanged: (_) => onChanged(),
        ),
        MedicationStrengthRow(data: data, issue: issue, onChanged: onChanged),
        MedicationDosageFormChips(data: data, onChanged: onChanged),
        InsetTextRow(
          label: context.tr('medications.reason'),
          hint: context.tr('medications.optional'),
          controller: data.reason,
          maxLength: 100,
          onChanged: (_) => onChanged(),
        ),
      ],
    );
  }
}

class MedicationPhotoTarget extends StatelessWidget {
  const MedicationPhotoTarget({
    super.key,
    required this.bytes,
    required this.onTap,
  });

  final Uint8List? bytes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Uint8List? bytes = this.bytes;
    return GestureDetector(
      onTap: onTap,
      child: Semantics(
        button: true,
        label: spoken(context.tr('photos.medication')),
        child: SizedBox(
          height: 196,
          width: double.infinity,
          child: bytes == null
              ? CustomPaint(
                  painter: MedicationPhotoBorder(),
                  child: const Center(
                    child: Icon(CupertinoIcons.camera, size: 30),
                  ),
                )
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.m),
                      child: Image.memory(bytes, fit: BoxFit.cover),
                    ),
                    const PhotoEditBadge(),
                  ],
                ),
        ),
      ),
    );
  }
}
