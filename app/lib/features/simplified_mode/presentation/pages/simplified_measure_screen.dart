import 'dart:async';

import 'package:app/features/simplified_mode/presentation/cubit/simplified_measurement_cubit.dart';
import 'package:app/features/simplified_mode/presentation/cubit/simplified_measurement_state.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_measure_form.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_measure_saved.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_measure_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SimplifiedMeasureScreen extends StatefulWidget {
  const SimplifiedMeasureScreen({super.key});

  @override
  State<SimplifiedMeasureScreen> createState() =>
      _SimplifiedMeasureScreenState();
}

class _SimplifiedMeasureScreenState extends State<SimplifiedMeasureScreen> {
  final SimplifiedMeasureForm _form = SimplifiedMeasureForm();

  @override
  void initState() {
    super.initState();
    final SimplifiedMeasurementState state = context
        .read<SimplifiedMeasurementCubit>()
        .state;
    _form.kind = state.task?.kind;
    // The cubit is made by this read before the listener exists
    if (state.status == SimplifiedMeasurementStatus.ready) {
      simplifiedMeasureArrived(_form, state);
    }
  }

  @override
  void dispose() {
    _form.note.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SimplifiedMeasurementCubit, SimplifiedMeasurementState>(
      listenWhen: simplifiedMeasureSettled,
      listener: (BuildContext context, SimplifiedMeasurementState state) =>
          setState(() => simplifiedMeasureArrived(_form, state)),
      builder: (BuildContext context, SimplifiedMeasurementState state) =>
          simplifiedMeasurePage(
            context,
            state,
            _form,
            onChanged: _refresh,
            onSave: () =>
                unawaited(saveSimplifiedMeasure(context, _form, _refresh)),
          ),
    );
  }
}

bool simplifiedMeasureSettled(
  SimplifiedMeasurementState before,
  SimplifiedMeasurementState after,
) =>
    (after.status == SimplifiedMeasurementStatus.ready &&
        before.status != SimplifiedMeasurementStatus.ready) ||
    (after.messageKey != null &&
        after.messageKey != before.messageKey &&
        after.status == SimplifiedMeasurementStatus.ready);

void simplifiedMeasureArrived(
  SimplifiedMeasureForm form,
  SimplifiedMeasurementState state,
) {
  if (!form.started) {
    form.started = true;
    form.show(state, form.kind ?? state.kinds.firstOrNull);
  } else {
    form.errorKey = state.messageKey;
  }
}
