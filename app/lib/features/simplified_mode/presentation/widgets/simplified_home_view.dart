import 'package:app/core/widgets/layout/logo_refresh.dart';
import 'package:app/core/widgets/loading/loading_note.dart';
import 'package:app/features/simplified_mode/domain/entities/simplified_day.dart';
import 'package:app/features/simplified_mode/domain/entities/today_schedule.dart';
import 'package:app/features/simplified_mode/presentation/cubit/simplified_mode_cubit.dart';
import 'package:app/features/simplified_mode/presentation/cubit/simplified_mode_state.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_button.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_home_body.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_style.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SimplifiedHomeView extends StatelessWidget {
  const SimplifiedHomeView({super.key, required this.state});

  final SimplifiedModeState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SimplifiedColors.canvas,
      body: SafeArea(
        child: switch ((state.status, state.day, state.schedule)) {
          (_, final SimplifiedDay day, final TodaySchedule schedule) =>
            LogoRefresh(
              onRefresh: context.read<SimplifiedModeCubit>().load,
              child: SimplifiedHomeBody(
                day: day,
                schedule: schedule,
                now: state.now,
                snoozes: state.snoozes,
              ),
            ),
          (SimplifiedModeStatus.failure, _, _) => SimplifiedLoadFailed(
            messageKey: state.messageKey,
          ),
          _ => const LoadingNote(),
        },
      ),
    );
  }
}

class SimplifiedLoadFailed extends StatelessWidget {
  const SimplifiedLoadFailed({super.key, required this.messageKey});

  final String? messageKey;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(SimplifiedStyle.page),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            context.tr(messageKey ?? 'error.unknown'),
            textAlign: TextAlign.center,
            style: SimplifiedStyle.text(
              SimplifiedStyle.body,
              color: SimplifiedColors.ink,
            ),
          ),
          const SizedBox(height: SimplifiedStyle.gap),
          SimplifiedButton(
            label: context.tr('simplified_mode.try_again'),
            onPressed: context.read<SimplifiedModeCubit>().load,
          ),
        ],
      ),
    );
  }
}
