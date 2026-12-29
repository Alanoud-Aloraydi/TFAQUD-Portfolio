import 'package:app/core/errors/network_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/features/prayer_times/domain/entities/prayer_city_failure.dart';
import 'package:app/features/prayer_times/domain/entities/prayer_day.dart';
import 'package:app/features/prayer_times/domain/repositories/prayer_times_repository.dart';
import 'package:app/features/prayer_times/domain/usecases/prayer_times_use_case.dart';
import 'package:app/features/prayer_times/presentation/cubit/prayer_times_cubit.dart';
import 'package:app/features/prayer_times/presentation/cubit/prayer_times_midnight.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

class _FakeRepository implements PrayerTimesRepository {
  int reads = 0;
  Failure? failure;
  String timeZone = 'Asia/Riyadh';

  @override
  Future<Result<PrayerDay, Failure>> getToday(String circleId) async {
    reads++;
    if (failure != null) return Error(failure!);
    return Success(
      PrayerDay(
        date: DateTime(2026, 11, 10),
        city: 'الرياض',
        timeZone: timeZone,
        times: const <Prayer, String>{
          Prayer.fajr: '04:30',
          Prayer.dhuhr: '11:40',
          Prayer.asr: '15:00',
          Prayer.maghrib: '17:20',
          Prayer.isha: '18:50',
        },
      ),
    );
  }
}

void main() {
  group('PrayerTimesCubit', () {
    late DateTime clock;
    setUp(() => clock = DateTime.utc(2026, 11, 10, 10));

    test('loads once per Riyadh day and again when the day changes', () async {
      final _FakeRepository repository = _FakeRepository();
      final PrayerTimesCubit cubit = PrayerTimesCubit(
        PrayerTimesUseCase(repository),
        clock: () => clock,
      );
      addTearDown(cubit.close);

      await cubit.load('circle-1', 'Asia/Riyadh');
      await cubit.load('circle-1', 'Asia/Riyadh');
      expect(repository.reads, 1);
      expect(cubit.state.status, PrayerTimesStatus.ready);

      clock = DateTime.utc(2026, 11, 10, 22);
      await cubit.load('circle-1', 'Asia/Riyadh');
      expect(repository.reads, 2);
    });

    test('a patient in another zone keeps their own day', () async {
      final _FakeRepository repository = _FakeRepository()
        ..timeZone = 'America/Toronto';
      final PrayerTimesCubit cubit = PrayerTimesCubit(
        PrayerTimesUseCase(repository),
        clock: () => clock,
      );
      addTearDown(cubit.close);

      clock = DateTime.utc(2026, 11, 10, 22);
      await cubit.load('circle-1', 'America/Toronto');
      await cubit.load('circle-1', 'America/Toronto');
      expect(repository.reads, 1);
    });

    test('a day read at 23:59 is read again at 00:00 of the patient', () async {
      final _FakeRepository repository = _FakeRepository();
      final PrayerTimesCubit cubit = PrayerTimesCubit(
        PrayerTimesUseCase(repository),
        clock: () => clock,
      );
      addTearDown(cubit.close);

      clock = DateTime.utc(2026, 11, 10, 20, 59);
      await cubit.load('circle-1', 'Asia/Riyadh');
      await cubit.load('circle-1', 'Asia/Riyadh');
      expect(repository.reads, 1);

      clock = DateTime.utc(2026, 11, 10, 21);
      await cubit.load('circle-1', 'Asia/Riyadh');
      expect(repository.reads, 2);
    });

    test('a new zone on the same day reads the times again', () async {
      final _FakeRepository repository = _FakeRepository();
      final PrayerTimesCubit cubit = PrayerTimesCubit(
        PrayerTimesUseCase(repository),
        clock: () => clock,
      );
      addTearDown(cubit.close);
      await cubit.load('circle-1', 'Asia/Riyadh');

      repository.timeZone = 'Africa/Cairo';
      await cubit.load('circle-1', 'Africa/Cairo');

      expect(repository.reads, 2);
      expect(cubit.state.day!.timeZone, 'Africa/Cairo');
    });

    test('a city typed by hand drops the times of the city before', () async {
      final _FakeRepository repository = _FakeRepository();
      final PrayerTimesCubit cubit = PrayerTimesCubit(
        PrayerTimesUseCase(repository),
        clock: () => clock,
      );
      addTearDown(cubit.close);
      await cubit.load('circle-1', 'Asia/Riyadh');

      repository.failure = const PrayerCityUnknownFailure();
      await cubit.reload();

      expect(cubit.state.status, PrayerTimesStatus.cityUnknown);
      expect(cubit.state.day, isNull);
    });

    test('a failed first read can be tried again', () async {
      final _FakeRepository repository = _FakeRepository()
        ..failure = const ServerFailure('error.unknown');
      final PrayerTimesCubit cubit = PrayerTimesCubit(
        PrayerTimesUseCase(repository),
        clock: () => clock,
      );
      addTearDown(cubit.close);

      await cubit.load('circle-1', 'Asia/Riyadh');
      expect(cubit.state.status, PrayerTimesStatus.failure);
      expect(cubit.state.messageKey, 'error.unknown');

      repository.failure = null;
      await cubit.reload();
      expect(cubit.state.status, PrayerTimesStatus.ready);
      expect(cubit.state.day, isNotNull);
    });

    test("a failed refresh keeps today's times", () async {
      final _FakeRepository repository = _FakeRepository();
      final PrayerTimesCubit cubit = PrayerTimesCubit(
        PrayerTimesUseCase(repository),
        clock: () => clock,
      );
      addTearDown(cubit.close);
      await cubit.load('circle-1', 'Asia/Riyadh');
      final PrayerDay shown = cubit.state.day!;

      repository.failure = const ServerFailure('error.unknown');
      await cubit.reload();

      expect(cubit.state.status, PrayerTimesStatus.ready);
      expect(cubit.state.day, shown);
    });

    test(
      "a failed refresh on a new day is a failure, not yesterday's times",
      () async {
        final _FakeRepository repository = _FakeRepository();
        final PrayerTimesCubit cubit = PrayerTimesCubit(
          PrayerTimesUseCase(repository),
          clock: () => clock,
        );
        addTearDown(cubit.close);
        await cubit.load('circle-1', 'Asia/Riyadh');

        clock = DateTime.utc(2026, 11, 10, 22);
        repository.failure = const ServerFailure('error.unknown');
        await cubit.reload();

        expect(cubit.state.status, PrayerTimesStatus.failure);
        expect(cubit.state.day, isNull);
      },
    );
  });
}
