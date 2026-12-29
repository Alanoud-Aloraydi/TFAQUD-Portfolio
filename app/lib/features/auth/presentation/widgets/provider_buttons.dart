import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/buttons/provider_button.dart';
import 'package:app/features/auth/domain/entities/identity_proof.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class ProviderButtons extends StatelessWidget {
  const ProviderButtons({
    super.key,
    required this.providers,
    required this.onPressed,
  });

  final Set<IdentityProvider> providers;
  final ValueChanged<IdentityProvider>? onPressed;

  @override
  Widget build(BuildContext context) {
    final ValueChanged<IdentityProvider>? press = onPressed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          context.tr('auth.or'),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        for (final IdentityProvider provider in providers) ...<Widget>[
          const SizedBox(height: AppSpacing.lg),
          switch (provider) {
            IdentityProvider.apple => AppleButton(
              onPressed: press == null ? null : () => press(provider),
            ),
            IdentityProvider.google => GoogleButton(
              onPressed: press == null ? null : () => press(provider),
            ),
          },
        ],
      ],
    );
  }
}
