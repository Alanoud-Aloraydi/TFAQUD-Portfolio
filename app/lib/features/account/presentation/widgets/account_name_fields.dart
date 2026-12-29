import 'package:app/core/constants/name_limits.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/forms/labeled_text_field.dart';
import 'package:app/core/widgets/loading/skeleton_card.dart';
import 'package:app/core/widgets/loading/skeleton_line.dart';
import 'package:app/core/widgets/loading/skeleton_page.dart';
import 'package:app/features/account/presentation/widgets/account_names.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

class AccountNameFields extends StatelessWidget {
  const AccountNameFields({
    super.key,
    required this.names,
    required this.onChanged,
  });

  final AccountNames names;
  final VoidCallback onChanged;

  String? _error(BuildContext context, TextEditingController name) =>
      names.isMissing(name) ? context.tr('common.field_required') : null;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LabeledTextField(
        label: context.tr('onboarding.first_name'),
        controller: names.first,
        maxLength: NameLimits.name,
        errorText: _error(context, names.first),
        onChanged: (_) => onChanged(),
      ),
      const SizedBox(height: AppSpacing.md),
      LabeledTextField(
        label: context.tr('onboarding.last_name'),
        controller: names.last,
        maxLength: NameLimits.name,
        errorText: _error(context, names.last),
        onChanged: (_) => onChanged(),
      ),
      const SizedBox(height: AppSpacing.md),
      LabeledTextField(
        label: context.tr('account.display_name'),
        controller: names.display,
        maxLength: NameLimits.displayName,
        errorText: _error(context, names.display),
        onChanged: (_) => onChanged(),
      ),
    ],
  );
}

class AccountSkeleton extends StatelessWidget {
  const AccountSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const SkeletonPage(
      padding: EdgeInsets.zero,
      scrollInsets: false,
      children: <Widget>[
        SkeletonSurface(
          child: Row(
            children: <Widget>[
              SkeletonCircle(size: 48),
              SizedBox(width: AppSpacing.md),
              Expanded(child: SkeletonLine(widthFactor: 0.5, height: 20)),
            ],
          ),
        ),
        SizedBox(height: AppSpacing.xl),
        SkeletonLine(widthFactor: 0.25, height: 16),
        SizedBox(height: AppSpacing.md),
        SkeletonDetailsCard(rows: 3),
        SizedBox(height: AppSpacing.xl),
        SkeletonLine(widthFactor: 0.8, height: 12),
        SizedBox(height: AppSpacing.md),
        SkeletonDetailsCard(rows: 2),
      ],
    );
  }
}
