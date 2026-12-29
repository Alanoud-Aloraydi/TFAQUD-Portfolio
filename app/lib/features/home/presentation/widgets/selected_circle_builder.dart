import 'package:app/core/widgets/task_viewer_scope.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:app/features/home/presentation/cubit/home_cubit.dart';
import 'package:app/features/home/presentation/cubit/home_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SelectedCircleBuilder extends StatelessWidget {
  const SelectedCircleBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, CareCircleSummary circle) builder;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<HomeCubit, HomeState, _Shown?>(
      selector: (state) {
        final CareCircleSummary? circle = state.data?.circles
            .where((circle) => circle.id == state.selectedCircleId)
            .firstOrNull;
        final String? accountId = state.data?.accountId;
        if (circle == null || accountId == null) return null;
        return (circle: circle, accountId: accountId);
      },
      builder: (context, shown) {
        if (shown == null) return const SizedBox.shrink();
        return KeyedSubtree(
          key: ValueKey(shown.circle.id),
          child: TaskViewerScope(
            accountId: shown.accountId,
            isPatient: shown.circle.isPatient,
            standsIn: shown.circle.standsInForPatient,
            child: builder(context, shown.circle),
          ),
        );
      },
    );
  }
}

typedef _Shown = ({CareCircleSummary circle, String accountId});
