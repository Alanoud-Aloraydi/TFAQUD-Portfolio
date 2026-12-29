import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/loading/launch_curtain.dart';
import 'package:app/core/widgets/loading/pulsing_logo.dart';
import 'package:app/features/auth/domain/entities/sign_in_result.dart';
import 'package:app/features/auth/presentation/cubit/splash_cubit.dart';
import 'package:app/features/auth/presentation/start_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SplashCubit, StartDestination>(
      listener: (context, destination) {
        if (destination != StartDestination.checking) {
          LaunchCurtain.ready.value = true;
        }
        final String? route = startRoute(destination);
        if (route != null) context.go(route);
      },
      builder: (context, destination) => Scaffold(
        backgroundColor: AppSemanticColors.surfaceContent,
        body: destination == StartDestination.unavailable
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.inset,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        context.tr('auth.session_check_failed'),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.inset),
                      FilledButton(
                        onPressed: context.read<SplashCubit>().decide,
                        child: Text(context.tr('auth.retry')),
                      ),
                    ],
                  ),
                ),
              )
            : const Center(child: PulsingLogo(size: AppSizes.loadingPage)),
      ),
    );
  }
}
