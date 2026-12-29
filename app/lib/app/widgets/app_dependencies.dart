import 'package:app/features/circles/domain/usecases/medical_file_use_case.dart';
import 'package:app/features/calendar_sync/domain/usecases/calendar_choices.dart';
import 'package:app/core/media/photo_repository.dart';
import 'package:app/features/circles/domain/usecases/circles_use_case.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:app/features/home/domain/usecases/export_record.dart';
import 'package:app/features/home/domain/usecases/settle_dose_retention.dart';
import 'package:app/features/measurements/domain/usecases/measurements_use_case.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:app/features/reminders/domain/usecases/dose_reminders.dart';
import 'package:app/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:app/features/snoozes/domain/usecases/task_snoozer.dart';
import 'package:app/features/snoozes/presentation/cubit/snoozes_cubit.dart';
import 'package:app/features/weather/domain/usecases/read_weather.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

/// Hands the use cases to the widgets so none of them asks GetIt
class AppDependencies extends StatelessWidget {
  const AppDependencies({super.key, required this.child});

  final Widget child;

  static RepositoryProvider<T> _given<T extends Object>() =>
      RepositoryProvider<T>(create: (_) => GetIt.I<T>());

  @override
  Widget build(BuildContext context) => MultiRepositoryProvider(
    providers: [
      _given<PhotoRepository>(),
      RepositoryProvider<PhotoCache>(create: (_) => GetIt.I<PhotoRepository>()),
      _given<CalendarChoices>(),
      _given<CirclesUseCase>(),
      _given<MedicalFileUseCase>(),
      _given<MyCirclesUseCase>(),
      _given<MedicationsUseCase>(),
      _given<MeasurementsUseCase>(),
      _given<ExportRecord>(),
      _given<SettleDoseRetention>(),
      _given<ReadWeather>(),
      BlocProvider<RemindersCubit>(
        create: (_) => RemindersCubit(GetIt.I<DoseReminders>()),
      ),
      BlocProvider<SnoozesCubit>(
        create: (_) => SnoozesCubit(GetIt.I<TaskSnoozer>()),
      ),
    ],
    child: child,
  );
}
