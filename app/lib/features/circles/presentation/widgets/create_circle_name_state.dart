import 'package:app/features/circles/presentation/cubit/create_circle_cubit.dart';
import 'package:app/features/circles/presentation/widgets/circle_feature_tile.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

mixin CreateCircleNameState<T extends StatefulWidget> on State<T> {
  late final TextEditingController customName = TextEditingController(
    text: context.read<CreateCircleCubit>().state.customName,
  );

  @override
  void dispose() {
    customName.dispose();
    super.dispose();
  }

  Future<void> create(CreateCircleCubit cubit) => createCircleAndOpen(
    context,
    cubit,
    presetName: context.tr('circles.preset.${cubit.state.namePreset.name}'),
  );
}
