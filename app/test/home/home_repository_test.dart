import 'package:app/features/circles/data/datasources/my_circles_local_data_source.dart';
import 'package:app/features/circles/data/models/my_circles_model.dart';
import 'package:app/app/bootstrap.dart';
import 'package:app/core/errors/auth_failures.dart';
import 'package:app/core/errors/data_failures.dart';
import 'package:app/features/circles/data/datasources/my_circles_remote_data_source.dart';
import 'package:app/features/circles/data/repositories/my_circles_repository_impl.dart';
import 'package:app/features/circles/domain/usecases/my_circles_use_case.dart';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:get_storage/get_storage.dart';

class _Storage extends Fake implements GetStorage {
  final values = <String, dynamic>{};
  bool unavailable = false;

  @override
  T? read<T>(String key) {
    if (unavailable) throw StateError('Storage unavailable');
    return values[key] as T?;
  }

  @override
  Future<void> write(String key, dynamic value) async {
    if (unavailable) throw StateError('Storage unavailable');
    values[key] = value;
  }
}

class _Remote extends Fake implements BaseMyCirclesRemoteDataSource {
  Object? error;
  Map<String, dynamic> payload = {
    'account': {
      'id': 'account-a',
      'display_name': 'Nora',
      'profile_complete': true,
    },
    'care_circles': [
      {'id': 'circle-id', 'name': 'Care for Nora'},
    ],
  };

  @override
  Future<MyCirclesModel> getMyCircles() async {
    if (error != null) throw error!;
    return MyCirclesModel.fromJson(payload);
  }
}

void main() {
  group('MyCirclesRepository', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    late _Storage storage;
    late _Remote remote;
    late MyCirclesRepositoryImpl repository;

    setUp(() {
      storage = _Storage();
      remote = _Remote();
      repository = MyCirclesRepositoryImpl(
        remote,
        MyCirclesLocalDataSource(storage),
      );
    });

    test(
      'core registration resolves the complete home dependency chain',
      () async {
        dotenv.loadFromString(envString: 'API_BASE_URL=http://127.0.0.1:5000');
        try {
          await configureDependencies();
          await GetIt.I.unregister<GetStorage>();
          GetIt.I.registerSingleton<GetStorage>(storage);
          expect(GetIt.I<MyCirclesUseCase>(), isA<MyCirclesUseCase>());
        } finally {
          await GetIt.I.reset();
        }
      },
    );

    test(
      "reads each circle's patient zone, the default from an older server",
      () {
        final circles = MyCirclesModel.fromJson({
          ...remote.payload,
          'care_circles': [
            {'id': 'a', 'name': 'A', 'time_zone': 'Europe/London'},
            {'id': 'b', 'name': 'B'},
          ],
        }).toEntity().circles;
        expect(circles.map((circle) => circle.timeZone), [
          'Europe/London',
          'Asia/Riyadh',
        ]);
      },
    );

    test('reads what the account may edit, area by area', () {
      final circles = MyCirclesModel.fromJson({
        ...remote.payload,
        'care_circles': [
          {
            'id': 'a',
            'name': 'A',
            'can_manage_medications': false,
            'can_manage_measurements': true,
            'can_manage_appointments': false,
          },
          {'id': 'b', 'name': 'B', 'can_manage_medications': true},
          {'id': 'c', 'name': 'C'},
        ],
      }).toEntity().circles;

      expect(
        circles.map(
          (circle) => (
            circle.canManageMedications,
            circle.canManageMeasurements,
            circle.canManageAppointments,
            circle.canRecord,
          ),
        ),
        [
          (false, true, false, true),
          (true, true, true, true),
          (false, false, false, false),
        ],
      );
    });

    test('the leader of a patient without a phone stands in for them', () {
      final circles = MyCirclesModel.fromJson({
        ...remote.payload,
        'care_circles': [
          {
            'id': 'a',
            'name': 'A',
            'is_leader': true,
            'patient_has_account': false,
          },
          {'id': 'b', 'name': 'B', 'is_leader': true},
          {
            'id': 'c',
            'name': 'C',
            'is_leader': false,
            'patient_has_account': false,
          },
          {'id': 'd', 'name': 'D'},
        ],
      }).toEntity().circles;

      expect(circles.map((circle) => circle.standsInForPatient), [
        true,
        false,
        false,
        false,
      ]);
    });

    test(
      'maps UUID strings and account identity from the API contract',
      () async {
        final result = await repository.getMyCircles();
        result.when((home) {
          expect(home.accountId, 'account-a');
          expect(home.displayName, 'Nora');
          expect(home.circles.single.id, 'circle-id');
          expect(() => home.circles.clear(), throwsUnsupportedError);
        }, (_) => fail('Expected a valid home response'));
      },
    );

    test('separate instances restore selection only for its account', () async {
      await repository.selectCircle('account-a', 'circle-id');
      final reopened = MyCirclesRepositoryImpl(
        remote,
        MyCirclesLocalDataSource(storage),
      );
      expect(reopened.selectedCircle('account-a'), 'circle-id');
      expect(reopened.selectedCircle('account-b'), isNull);
      expect(storage.values.values, ['circle-id']);
    });

    test(
      'unavailable local storage does not prevent loading real circles',
      () async {
        storage.unavailable = true;
        expect(repository.selectedCircle('account-a'), isNull);
        expect((await repository.getMyCircles()).isSuccess(), isTrue);
        final result = await repository.selectCircle('account-a', 'circle-id');
        result.when((_) => fail('Expected a storage failure'), (failure) {
          expect(failure, isA<CacheFailure>());
        });
      },
    );

    test(
      'a rejected session remains distinguishable from network failure',
      () async {
        remote.error = DioException(
          requestOptions: RequestOptions(),
          type: DioExceptionType.badResponse,
          response: Response(requestOptions: RequestOptions(), statusCode: 401),
        );
        final result = await repository.getMyCircles();
        result.when((_) => fail('Expected authentication failure'), (failure) {
          expect(failure, isA<UnauthorizedFailure>());
        });
      },
    );

    test(
      'malformed API data becomes a failure instead of partial home data',
      () async {
        remote.payload = {'account': null, 'care_circles': []};
        expect((await repository.getMyCircles()).isError(), isTrue);
      },
    );
  });
}
