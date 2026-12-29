import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/features/circles/domain/entities/emergency_card.dart';
import 'package:app/features/circles/presentation/cubit/emergency_card_cubit.dart';
import 'package:app/features/circles/presentation/widgets/emergency_card_lines.dart';
import 'package:app/features/circles/presentation/widgets/emergency_card_text.dart';
import 'package:app/features/circles/presentation/widgets/emergency_medicines_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class EmergencyCardBody extends StatelessWidget {
  const EmergencyCardBody({
    super.key,
    required this.card,
    required this.birthDate,
    required this.words,
  });

  final EmergencyCard card;
  final DateTime? birthDate;
  final EmergencyCardText words;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.inset),
      decoration: ShapeDecoration(
        color: AppSemanticColors.surfaceContent,
        shape: AppRadius.shape(
          AppRadius.m,
          side: const BorderSide(
            color: AppSemanticColors.textSupporting,
            width: AppSizes.borderEmphasis,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          EmergencyCardTop(words: words),
          const SizedBox(height: AppSpacing.md),
          EmergencyCardIdentity(
            fullName: card.fullName,
            birthDate: birthDate,
            bloodType: card.profile.bloodType,
            words: words,
          ),
          const SizedBox(height: AppSpacing.md),
          ...emergencyCardLines(words, card.profile),
          const EmergencyRule(),
          EmergencyMedicines(words: words),
          const EmergencyRule(),
          EmergencyContacts(contacts: card.contacts, words: words),
          const SizedBox(height: AppSpacing.md),
          Text(
            words.t('updated'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class EmergencyRule extends StatelessWidget {
  const EmergencyRule({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Divider(
        height: AppSizes.divider,
        color: AppSemanticColors.segmentTrack,
      ),
    );
  }
}

class EmergencyMedicines extends StatelessWidget {
  const EmergencyMedicines({super.key, required this.words});

  final EmergencyCardText words;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Text(
        words.t('current_medications'),
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: AppSemanticColors.textSupporting),
      ),
      const SizedBox(height: AppSpacing.sm),
      BlocSelector<
        EmergencyCardCubit,
        EmergencyCardState,
        EmergencyMedicinesRead
      >(
        selector: (EmergencyCardState state) => state.medicines,
        builder: (BuildContext context, EmergencyMedicinesRead medicines) =>
            EmergencyMedicinesList(medicines: medicines, words: words),
      ),
    ],
  );
}

class EmergencyCardTop extends StatelessWidget {
  const EmergencyCardTop({super.key, required this.words});

  final EmergencyCardText words;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      children: <Widget>[
        EmergencyBadge(label: words.t('title')),
        const Spacer(),
        Icon(
          NoticeIcons.lock,
          size: AppSizes.iconSmall,
          color: context.tokens.textSecondary,
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          words.t('read_only'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );
}

class EmergencyBadge extends StatelessWidget {
  const EmergencyBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: const ShapeDecoration(
        color: AppSemanticColors.statusError,
        shape: StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            CareIcons.firstAid,
            size: AppSizes.iconSmall,
            color: AppSemanticColors.surfaceContent,
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: AppSemanticColors.surfaceContent),
          ),
        ],
      ),
    );
  }
}

class EmergencyCardIdentity extends StatelessWidget {
  const EmergencyCardIdentity({
    super.key,
    required this.fullName,
    required this.birthDate,
    required this.bloodType,
    required this.words,
  });

  final String fullName;
  final DateTime? birthDate;
  final String? bloodType;
  final EmergencyCardText words;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final DateTime? born = birthDate;
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(fullName, style: text.headlineMedium),
              if (born != null) Text(words.age(born), style: text.bodySmall),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        EmergencyBloodType(label: words.t('blood_type'), value: bloodType),
      ],
    );
  }
}

class EmergencyBloodType extends StatelessWidget {
  const EmergencyBloodType({
    super.key,
    required this.label,
    required this.value,
  });

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: ShapeDecoration(
        color: AppSemanticColors.textPrimary,
        shape: AppRadius.shape(AppRadius.s),
      ),
      child: MergeSemantics(
        child: Column(
          children: <Widget>[
            Text(
              label,
              style: text.bodySmall?.copyWith(
                color: AppSemanticColors.onInkSupporting,
              ),
            ),
            Text(
              value ?? '—',
              textDirection: TextDirection.ltr,
              style: text.headlineMedium?.copyWith(
                color: AppSemanticColors.surfaceContent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
