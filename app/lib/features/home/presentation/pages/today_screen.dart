import 'package:app/features/home/presentation/widgets/record_export_sheet.dart';
import 'package:app/features/home/domain/usecases/settle_dose_retention.dart';

import 'dart:async';

import 'package:app/core/localization/medication_format.dart';
import 'package:app/core/localization/spoken_arabic.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/app_text_theme.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/utils/scroll_insets.dart';
import 'package:app/core/widgets/feedback/attention_box.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/features/home/presentation/cubit/dose_retention_cubit.dart';
import 'package:app/features/home/presentation/cubit/home_cubit.dart';
import 'package:app/features/home/presentation/cubit/home_state.dart';
import 'package:app/features/home/presentation/widgets/home_add_sheet.dart';
import 'package:app/features/home/presentation/widgets/selected_circle_builder.dart';
import 'package:app/features/home/presentation/widgets/today_content.dart';
import 'package:app/features/home/presentation/widgets/today_header.dart';
import 'package:app/features/home/presentation/widgets/weather_icon.dart';
import 'package:app/features/weather/presentation/widgets/weather_now.dart';
import 'package:app/features/home/presentation/widgets/weather_sheet.dart';
import 'package:app/features/medications/domain/entities/dose_retention.dart';
import 'package:app/features/medications/presentation/cubit/medications_cubit.dart';
import 'package:app/features/weather/domain/entities/patient_weather.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayScreen> {
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SelectedCircleBuilder(
    builder: (context, circle) => SingleChildScrollView(
      padding: context.scrollPadding(const EdgeInsets.all(AppSpacing.lg)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TodayHeader(
            now: PatientClockScope.of(context).now(),
            weather: BlocSelector<HomeCubit, HomeState, (double?, double?)>(
              selector: (state) =>
                  (state.data?.latitude, state.data?.longitude),
              builder: (context, point) =>
                  TodayWeather(latitude: point.$1, longitude: point.$2),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          DoseRetentionNotice(circleId: circle.id),
          TodayContent(
            circleId: circle.id,
            canManage: circle.canRecord,
            onAdd: circle.canRecord
                ? () => showHomeAddSheet(context, circle: circle)
                : null,
          ),
        ],
      ),
    ),
  );
}

// Nothing shows without the city's place or an answer so the page never waits for it
class TodayWeather extends StatelessWidget {
  const TodayWeather({
    super.key,
    required this.latitude,
    required this.longitude,
  });

  final double? latitude;
  final double? longitude;

  @override
  Widget build(BuildContext context) => WeatherNow(
    latitude: latitude,
    longitude: longitude,
    builder: (BuildContext context, PatientWeather? weather) => weather == null
        ? const SizedBox.shrink()
        : WeatherCapsule(weather: weather),
  );
}

class WeatherCapsule extends StatelessWidget {
  const WeatherCapsule({super.key, required this.weather});

  final PatientWeather weather;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String condition = context.tr(
      'weather.condition.${weather.condition}',
    );
    void open() => unawaited(showWeatherSheet(context, weather, condition));
    return Semantics(
      button: true,
      label: spoken(
        context.tr(
          'weather.spoken',
          args: <String>['${weather.degrees}', condition],
        ),
      ),
      onTap: open,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.capsule),
        onTap: open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touch),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(weatherIcon(weather), size: AppSizes.iconSmall),
              const SizedBox(width: AppSpacing.tight),
              Text(
                context.tr(
                  'weather.degrees',
                  args: <String>['${weather.degrees}'],
                ),
                style: text.bodySmall?.copyWith(
                  fontWeight: AppTextTheme.bold,
                  color: AppSemanticColors.textPrimary,
                ),
              ),
              const SizedBox(width: AppSpacing.tight),
              Flexible(child: Text(condition, style: text.bodySmall)),
            ],
          ),
        ),
      ),
    );
  }
}

class DoseRetentionNotice extends StatelessWidget {
  const DoseRetentionNotice({super.key, required this.circleId});

  final String circleId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey<String>(circleId),
    create: (context) =>
        DoseRetentionCubit(context.read<SettleDoseRetention>(), circleId)
          ..load(),
    child: BlocBuilder<DoseRetentionCubit, DoseRetentionRead>(
      builder: (BuildContext context, DoseRetentionRead memory) {
        final DateTime? through = memory.read
            ? DoseRetention.goingThrough(
                PatientClockScope.of(context).today(),
                context.watch<MedicationsCubit>().state.plans,
                memory.settled,
              )
            : null;
        if (through == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          child: AttentionBox(
            title: context.tr('dose_retention.title'),
            child: DoseRetentionActions(circleId: circleId, through: through),
          ),
        );
      },
    ),
  );
}

class DoseRetentionActions extends StatelessWidget {
  const DoseRetentionActions({
    super.key,
    required this.circleId,
    required this.through,
  });

  final String circleId;

  final DateTime through;

  Future<void> _export(BuildContext context) async {
    final DoseRetentionCubit cubit = context.read<DoseRetentionCubit>();
    final DateTime today = PatientClockScope.of(context).today();
    await showRecordExportSheet(context, circleId: circleId);
    await cubit.settle(today);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      const SizedBox(height: AppSpacing.sm),
      Text(
        context.tr(
          'dose_retention.body',
          args: <String>[formatMedicationDate(context, through)],
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      FilledButton(
        onPressed: () => _export(context),
        child: Text(context.tr('dose_retention.export')),
      ),
      TextButton(
        onPressed: () => context.read<DoseRetentionCubit>().settle(
          DoseRetention.laterThrough(through),
        ),
        child: Text(context.tr('dose_retention.later')),
      ),
    ],
  );
}
