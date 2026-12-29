import 'package:app/core/widgets/overlays/app_alert.dart';
import 'package:app/features/account/presentation/cubit/account_cubit.dart';
import 'package:app/features/account/presentation/cubit/account_state.dart';
import 'package:app/features/circles/domain/entities/account_summary.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

Future<void> answerDeletePrompt(
  BuildContext context,
  AccountCubit cubit,
  DeletePrompt prompt, {
  Future<bool?> Function(BuildContext context) confirm =
      showDeleteConfirmDialog,
}) async {
  switch (prompt) {
    case DeletePrompt.none:
      return;
    case DeletePrompt.confirm:
      final bool? agreed = await confirm(context);
      if (agreed == true) {
        await cubit.confirmDelete();
      } else {
        cubit.cancelDelete();
      }
    case DeletePrompt.patientChoice:
      final PatientChoice? choice = await showPatientChoiceDialog(context);
      if (choice == null) {
        cubit.cancelDelete();
      } else {
        await cubit.choosePatient(choice);
      }
    case DeletePrompt.lastManager:
      final bool? agreedToAll = await showLastManagerDialog(context);
      if (agreedToAll == true) {
        await cubit.confirmLastManager();
      } else {
        cubit.cancelDelete();
      }
  }
}

Future<PatientChoice?> showPatientChoiceDialog(BuildContext context) {
  return showAppAlert<PatientChoice>(
    context,
    title: context.tr('account.patient_choice_title'),
    message: context.tr('account.patient_choice_body'),
    actions: <AppAlertAction<PatientChoice>>[
      AppAlertAction<PatientChoice>(
        label: context.tr('account.patient_choice_keep'),
        value: PatientChoice.keep,
        primary: true,
      ),
      AppAlertAction<PatientChoice>(
        label: context.tr('account.patient_choice_delete'),
        value: PatientChoice.delete,
        destructive: true,
      ),
      AppAlertAction<PatientChoice>(label: context.tr('common.cancel')),
    ],
  );
}

Future<bool?> showDeleteConfirmDialog(BuildContext context) {
  return confirmDestructive(
    context,
    title: 'account.delete_title',
    body: 'account.delete_body',
    yes: 'account.delete_confirm',
  );
}

Future<bool?> showLastManagerDialog(BuildContext context) {
  return confirmDestructive(
    context,
    title: 'account.last_manager_title',
    body: 'account.last_manager_body',
    yes: 'account.last_manager_confirm',
  );
}

Future<bool?> showCancelRequestDialog(BuildContext context) {
  return confirmDestructive(
    context,
    title: 'circles.cancel_confirm_title',
    body: 'circles.cancel_confirm_body_sender',
    yes: 'circles.cancel_confirm_yes',
    no: 'circles.cancel_confirm_no',
  );
}

Future<bool?> confirmDestructive(
  BuildContext context, {
  required String title,
  required String body,
  required String yes,
  String no = 'common.cancel',
}) {
  return showAppAlert<bool>(
    context,
    title: context.tr(title),
    message: context.tr(body),
    actions: <AppAlertAction<bool>>[
      AppAlertAction<bool>(label: context.tr(no), value: false),
      AppAlertAction<bool>(
        label: context.tr(yes),
        value: true,
        destructive: true,
      ),
    ],
  );
}
