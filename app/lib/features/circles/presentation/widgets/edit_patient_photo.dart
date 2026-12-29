import 'package:app/core/media/photo_ref.dart';
import 'package:app/core/media/person_photo.dart';
import 'package:app/features/circles/domain/entities/circle_overview.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

PhotoRef patientPhoto(String circleId, CircleOverview overview) =>
    overview.patientIsYou ? const AccountPhoto() : PatientPhoto(circleId);

Future<void> editPatientPhoto(
  BuildContext context, {
  required String circleId,
  required CircleOverview overview,
  required VoidCallback onSaved,
}) => showPersonPhotoSheet(
  context,
  title: context.tr(
    'photos.patient_photo',
    args: <String>[overview.patientName],
  ),
  name: overview.patientName,
  photo: patientPhoto(circleId, overview),
  avatarCode: overview.patientAvatarCode,
  onSaved: onSaved,
);
