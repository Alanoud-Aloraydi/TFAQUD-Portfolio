import 'package:app/core/constants/icons/action_icons.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/localization/medication_format.dart';
import 'package:app/core/localization/spoken_arabic.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/utils/phone_call.dart';
import 'package:app/core/widgets/loading/loading_note.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/features/circles/domain/entities/emergency_contact.dart';
import 'package:app/features/circles/presentation/cubit/emergency_card_cubit.dart';
import 'package:app/features/circles/presentation/widgets/emergency_card_text.dart';
import 'package:app/features/circles/presentation/widgets/medical_texts.dart';
import 'package:app/features/medications/domain/entities/medication_plan.dart';
import 'package:app/features/medications/domain/entities/medication_schedule.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class EmergencyMedicinesList extends StatelessWidget {
  const EmergencyMedicinesList({
    super.key,
    required this.medicines,
    required this.words,
  });

  final EmergencyMedicinesRead medicines;
  final EmergencyCardText words;

  @override
  Widget build(BuildContext context) {
    if (medicines.messageKey case final String message) {
      return TextButton(
        onPressed: context.read<EmergencyCardCubit>().loadMedicines,
        child: Text(context.tr(message)),
      );
    }
    final List<MedicationPlan>? plans = medicines.plans;
    if (plans == null) return const LoadingNote();
    final DateTime today = PatientClockScope.of(context).today();
    final List<MedicationPlan> current = <MedicationPlan>[
      for (final MedicationPlan plan in plans)
        if (!plan.isPreviousOn(today) && !plan.isScheduledOn(today)) plan,
    ];
    if (current.isEmpty) {
      return Text(
        words.t('no_current_medications'),
        style: Theme.of(context).textTheme.titleSmall,
      );
    }
    return Column(
      children: <Widget>[
        for (final MedicationPlan plan in current) ...<Widget>[
          if (plan != current.first) const SizedBox(height: AppSpacing.sm),
          EmergencyMedicine(plan: plan, words: words),
        ],
      ],
    );
  }
}

class EmergencyMedicine extends StatelessWidget {
  const EmergencyMedicine({super.key, required this.plan, required this.words});

  final MedicationPlan plan;
  final EmergencyCardText words;

  @override
  Widget build(BuildContext context) {
    final TextStyle? small = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: AppSemanticColors.textSupporting);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: EmergencyMedicineName(
                plan: plan,
                words: words,
                small: small,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            EmergencyMedicineTimes(plan: plan, words: words, small: small),
          ],
        ),
      ),
    );
  }
}

class EmergencyMedicineTimes extends StatelessWidget {
  const EmergencyMedicineTimes({
    super.key,
    required this.plan,
    required this.words,
    required this.small,
  });

  final MedicationPlan plan;
  final EmergencyCardText words;
  final TextStyle? small;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: <Widget>[
      for (final MedicationSchedule schedule in plan.version.schedules)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              words.clock(schedule.time),
              textDirection: TextDirection.ltr,
              style: small,
            ),
            // Without it «2» and «11:00» read as «211:00»
            Text(' • ', style: small),
            Text(
              '${formatMedicationNumber(schedule.doseValue)} '
              '${words.unit(schedule.doseUnit.name)}',
              style: small,
            ),
          ],
        ),
    ],
  );
}

class EmergencyMedicineName extends StatelessWidget {
  const EmergencyMedicineName({
    super.key,
    required this.plan,
    required this.words,
    required this.small,
  });

  final MedicationPlan plan;
  final EmergencyCardText words;
  final TextStyle? small;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Text(plan.version.name, style: Theme.of(context).textTheme.titleSmall),
      // Own left to right run so «500 mg» never reads «mg 500»
      Wrap(
        spacing: AppSpacing.xs,
        children: <Widget>[
          Text(
            '${formatMedicationNumber(plan.version.strengthValue)} '
            '${plan.version.strengthUnit.symbol}',
            textDirection: TextDirection.ltr,
            style: small,
          ),
          Text(words.form(plan.version.dosageForm.name), style: small),
        ],
      ),
    ],
  );
}

class EmergencyContacts extends StatelessWidget {
  const EmergencyContacts({
    super.key,
    required this.contacts,
    required this.words,
  });

  final List<EmergencyContact> contacts;
  final EmergencyCardText words;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(words.t('call'), style: text.bodySmall),
        if (contacts.isEmpty)
          Text(words.t('no_contacts'), style: text.titleSmall),
        for (final EmergencyContact contact in contacts)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: EmergencyContactRow(contact: contact, words: words),
          ),
      ],
    );
  }
}

class EmergencyContactRow extends StatelessWidget {
  const EmergencyContactRow({
    super.key,
    required this.contact,
    required this.words,
  });

  final EmergencyContact contact;
  final EmergencyCardText words;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String number = MedicalTexts.phone(contact);
    final String who = '${contact.name}، ${words.relation(contact)}';
    return Material(
      color: AppSemanticColors.surfaceContent,
      shape: AppRadius.shape(AppRadius.s),
      clipBehavior: Clip.antiAlias,
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: InkWell(
            onTap: () => callNumber(number),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      who,
                      style: text.titleSmall,
                      semanticsLabel: spoken(who),
                    ),
                  ),
                  Text(
                    number,
                    textDirection: TextDirection.ltr,
                    style: text.bodySmall,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  const Icon(
                    PeopleIcons.phoneCall,
                    size: AppSizes.iconSmall,
                    color: AppSemanticColors.statusSuccess,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
