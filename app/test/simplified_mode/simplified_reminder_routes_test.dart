import 'package:app/features/simplified_mode/presentation/widgets/simplified_contact_lines.dart';
import 'package:app/features/simplified_mode/domain/usecases/simplified_settings.dart';
import 'package:app/core/utils/shown_circle_clock.dart';
import 'package:app/features/snoozes/domain/entities/task_snooze.dart';
import 'package:app/features/snoozes/presentation/cubit/snoozes_cubit.dart';
import 'package:app/core/utils/watched.dart';
import 'package:app/core/navigation/routes.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/core/localization/spoken_arabic.dart';
import 'package:app/core/utils/patient_clock.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/measurement_occurrence.dart';
import 'package:app/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:app/features/simplified_mode/data/datasources/simplified_preferences.dart';
import 'package:app/features/simplified_mode/domain/entities/reminder_payload.dart';
import 'package:app/features/simplified_mode/domain/entities/simplified_day.dart';
import 'package:app/features/simplified_mode/domain/entities/today_task.dart';
import 'package:app/features/simplified_mode/domain/usecases/simplified_mode_use_case.dart';
import 'package:app/features/simplified_mode/presentation/cubit/simplified_mode_cubit.dart';
import 'package:app/features/simplified_mode/presentation/cubit/simplified_settings_cubit.dart';
import 'package:app/features/simplified_mode/presentation/pages/simplified_reminder_screen.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_texts.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:multiple_result/multiple_result.dart';

import '../support/widget_harness.dart';
import '../support/phone_fakes.dart';

final MeasurementOccurrence _pressure = MeasurementOccurrence(
  planId: 'm-1',
  versionId: 'v-1',
  kind: MeasurementKind.bp,
  scheduledOn: DateTime(2026, 11, 9),
  time: '11:30',
  deadlineAt: DateTime.utc(2026, 11, 9, 12),
  status: MeasurementStatus.due,
);

class _UseCase implements SimplifiedModeUseCase {
  final WatchedValue<Map<String, TaskSnooze>> _snoozes =
      WatchedValue<Map<String, TaskSnooze>>(const <String, TaskSnooze>{});

  @override
  Future<Result<SimplifiedDay, Failure>> loadDay(DateTime now) async => Success(
    SimplifiedDay(
      circleId: 'c-1',
      circleName: 'دائرتي',
      accountId: 'a-1',
      isPatient: true,
      displayName: 'مريم',
      timeZone: 'Asia/Riyadh',
      doses: const [],
      measurements: <MeasurementOccurrence>[_pressure],
      appointments: const [],
      family: const [],
      reasons: const <String, String>{},
    ),
  );

  @override
  Watched<Map<String, TaskSnooze>> get snoozes => _snoozes;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('SimplifiedReminderRoutes', () {
    setUpAll(initTestLocalization);

    late SimplifiedModeCubit cubit;

    Future<ValueNotifier<Object?>> open(WidgetTester tester) async {
      final ValueNotifier<Object?> arrived = ValueNotifier<Object?>(null);
      cubit = SimplifiedModeCubit(
        _UseCase(),
        phone: FakeSignedInPhone(),
        photos: FakePhotoCache(),
        shownClock: ShownCircleClock(),
        clock: () => noonInRiyadh,
      );
      await cubit.load();
      final GoRouter router = GoRouter(
        initialLocation: Routes.simplifiedReminder,
        routes: <RouteBase>[
          GoRoute(
            path: Routes.simplifiedReminder,
            builder: (context, state) => MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<SimplifiedModeCubit>.value(value: cubit),
                BlocProvider<RemindersCubit>(
                  create: (_) => RemindersCubit(FakeDoseReminders()),
                ),
                BlocProvider<SnoozesCubit>(
                  create: (_) => SnoozesCubit(FakeDoseReminders()),
                ),
                BlocProvider<SimplifiedSettingsCubit>(
                  create: (_) => SimplifiedSettingsCubit(
                    SimplifiedSettings(SimplifiedPreferences()),
                  )..load(),
                ),
              ],
              child: const SimplifiedReminderScreen(
                request: ReminderRequest(TodayTaskKind.measurement),
              ),
            ),
          ),
          GoRoute(
            path: Routes.simplifiedMeasurePath,
            builder: (context, state) {
              arrived.value = (
                'measure',
                state.pathParameters['circleId'],
                state.extra,
              );
              return const Text('measure page');
            },
          ),
          GoRoute(
            path: Routes.simplifiedSnooze,
            builder: (context, state) {
              arrived.value = ('snooze', null, state.extra);
              return const Text('snooze page');
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await pumpArabic(tester, router: router);
      return arrived;
    }

    Future<void> answer(WidgetTester tester, String label) async {
      final Finder word = find.descendant(
        of: find.byWidgetPredicate(
          (Widget widget) =>
              widget is Semantics && widget.properties.label == spoken(label),
        ),
        matching: find.text(label),
      );
      await tester.ensureVisible(word);
      await tester.pumpAndSettle();
      await tester.tap(word);
      await tester.pumpAndSettle();
    }

    testWidgets('«أقيس الآن» opens the measure page of the circle with the '
        'reading chosen', (tester) async {
      final ValueNotifier<Object?> arrived = await open(tester);

      await answer(tester, 'simplified_mode.measure_now'.tr());

      expect(arrived.value, ('measure', 'c-1', _pressure));
      expect(find.text('measure page'), findsOneWidget);
      await cubit.close();
    });

    testWidgets('«ذكّرني لاحقًا» opens the snooze page with the same task', (
      tester,
    ) async {
      final ValueNotifier<Object?> arrived = await open(tester);

      await answer(tester, 'simplified_mode.remind_later'.tr());

      final (String page, Object? _, Object? extra) =
          arrived.value! as (String, String?, Object?);
      expect(page, 'snooze');
      expect((extra! as TodayTask).measurement, _pressure);
      expect(find.text('snooze page'), findsOneWidget);
      await cubit.close();
    });

    testWidgets('«بعد كذا» is counted on the patient clock, not the phone', (
      tester,
    ) async {
      late String until;
      await pumpArabic(
        tester,
        clock: PatientClock('Europe/London'),
        home: Builder(
          builder: (context) {
            until = simplifiedUntil(
              context,
              DateTime.utc(2026, 7, 1, 14),
              DateTime.utc(2026, 7, 1, 12),
            );
            return const SizedBox();
          },
        ),
      );

      expect(until, isNot('simplified_mode.now'.tr()));
      expect(
        PatientClockScope.of(tester.element(find.byType(SizedBox))).zone,
        'Europe/London',
      );
    });
  });
}
