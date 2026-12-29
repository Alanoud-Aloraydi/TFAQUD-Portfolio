import 'package:app/core/media/photo_repository.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/core/localization/app_calendar.dart';
import 'package:app/core/localization/calendar_texts.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/utils/calendar_month.dart';
import 'package:app/core/utils/scroll_insets.dart';
import 'package:app/core/widgets/calendar_scope.dart';
import 'package:app/core/widgets/layout/refresh_scope.dart';
import 'package:app/core/widgets/navigation/white_filter_menu.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_readings_cubit.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_readings_loading.dart';
import 'package:app/features/measurements/presentation/widgets/measurement_attention_section.dart';
import 'package:app/features/measurements/presentation/widgets/measurement_record_content.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MeasurementRecordSection extends StatelessWidget {
  const MeasurementRecordSection({
    super.key,
    required this.circleId,
    required this.header,
    this.onAddReading,
  });

  final String circleId;
  final Widget header;

  final VoidCallback? onAddReading;

  @override
  Widget build(BuildContext context) => BlocProvider<MeasurementReadingsCubit>(
    create: (context) => MeasurementReadingsCubit(
      context.read<MeasurementsUseCase>(),
      Listenable.merge(<Listenable?>[
        context.read<PhotoCache>().changes,
        RefreshScope.pullsOf(context),
      ]),
    ),
    child: _MeasurementRecordBody(
      circleId: circleId,
      header: header,
      onAddReading: onAddReading,
    ),
  );
}

class _MeasurementRecordBody extends StatefulWidget {
  const _MeasurementRecordBody({
    required this.circleId,
    required this.header,
    this.onAddReading,
  });

  final String circleId;
  final Widget header;
  final VoidCallback? onAddReading;

  @override
  State<_MeasurementRecordBody> createState() => _MeasurementRecordBodyState();
}

class _MeasurementRecordBodyState extends State<_MeasurementRecordBody> {
  MeasurementRecordFilter _filter = MeasurementRecordFilter.all;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<MeasurementReadingsCubit, MeasurementReadingsState>(
        builder: (context, state) => ListView(
          padding: context.scrollPadding(const EdgeInsets.all(AppSpacing.lg)),
          children: <Widget>[
            widget.header,
            const SizedBox(height: AppSpacing.md),
            if (showsMonths(state)) ...<Widget>[
              MeasurementRecordFilterMenu(
                selected: _filter,
                onChanged: (value) => setState(() => _filter = value),
              ),
              const SizedBox(height: AppSpacing.md),
              MonthSwitcher(
                month: month,
                canGoForward: month != thisMonth,
                canGoBack: canGoBack(state),
                onChange: changeMonth,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            ...measurementRecordContent(
              state,
              circleId: widget.circleId,
              month: month,
              filter: _filter,
              onRetry: loadMonth,
              onAddReading: widget.onAddReading,
            ),
          ],
        ),
      );

  late final MeasurementReadingsCubit readings = context
      .read<MeasurementReadingsCubit>();

  late CalendarMonth month = thisMonth;
  bool _started = false;

  DateTime get _today => PatientClockScope.of(context).today();
  DateCalendar get _calendar => CalendarScope.of(context);

  CalendarMonth get thisMonth => CalendarMonth.of(_today, _calendar);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started && month.calendar == _calendar) return;
    if (_started) month = thisMonth;
    _started = true;
    loadMonth();
  }

  void loadMonth() => readings.load(widget.circleId, month.first, month.last);

  void changeMonth(int offset) {
    final CalendarMonth candidate = month.shift(offset);
    if (candidate.isAfter(thisMonth)) return;
    setState(() => month = candidate);
    loadMonth();
  }

  @override
  void initState() {
    super.initState();
    readings.loadFirstDay(widget.circleId);
  }

  @override
  void didUpdateWidget(_MeasurementRecordBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.circleId == oldWidget.circleId) return;
    readings.loadFirstDay(widget.circleId);
    loadMonth();
  }

  bool showsMonths(MeasurementReadingsState state) =>
      state.readings.isNotEmpty ||
      state.firstDayFailed ||
      state.firstDay != null;

  bool canGoBack(MeasurementReadingsState state) {
    final DateTime? first = state.firstDay;
    return state.firstDayFailed ||
        (first != null &&
            month.isAfter(CalendarMonth.of(first, month.calendar)));
  }
}

class MeasurementRecordFilterMenu extends StatelessWidget {
  const MeasurementRecordFilterMenu({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final MeasurementRecordFilter selected;
  final ValueChanged<MeasurementRecordFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return WhiteFilterMenu<MeasurementRecordFilter>(
      options: <MeasurementRecordFilter, String>{
        for (final MeasurementRecordFilter value
            in MeasurementRecordFilter.values)
          value: context.tr(value.labelKey),
      },
      selected: selected,
      onChanged: onChanged,
    );
  }
}

class MonthSwitcher extends StatelessWidget {
  const MonthSwitcher({
    super.key,
    required this.month,
    required this.canGoForward,
    required this.onChange,
    this.canGoBack = true,
  });

  final CalendarMonth month;
  final bool canGoForward;
  final bool canGoBack;

  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        IconButton(
          tooltip: context.tr('measurements.previous_month'),
          onPressed: canGoBack ? () => onChange(-1) : null,
          icon: const Icon(CupertinoIcons.chevron_right),
        ),
        Expanded(
          child: Text(
            calendarMonthTitle(context, month),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          tooltip: context.tr('measurements.next_month'),
          onPressed: canGoForward ? () => onChange(1) : null,
          icon: const Icon(CupertinoIcons.chevron_left),
        ),
      ],
    );
  }
}
