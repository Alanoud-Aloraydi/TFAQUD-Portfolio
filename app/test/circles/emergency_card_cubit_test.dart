import 'package:app/features/circles/domain/usecases/medical_file_use_case.dart';
import 'package:app/core/errors/network_failures.dart';

import 'dart:async';
import 'dart:typed_data';

import 'package:app/core/errors/auth_failures.dart';
import 'package:app/core/errors/failure.dart';
import 'package:app/features/circles/domain/entities/card_picture.dart';
import 'package:app/features/circles/domain/entities/medical_file.dart';
import 'package:app/features/circles/domain/repositories/emergency_card_exporter.dart';
import 'package:app/features/circles/domain/usecases/share_emergency_card.dart';
import 'package:app/features/circles/presentation/cubit/emergency_card_cubit.dart';
import 'package:app/features/medications/domain/entities/medication_plan.dart';
import 'package:app/features/medications/domain/repositories/medications_repository.dart';
import 'package:app/features/medications/domain/usecases/medications_use_case.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiple_result/multiple_result.dart';

import '../support/circles_fakes.dart';

void main() {
  group('EmergencyCardCubit', () {
    late CirclesFakeRepository circles;
    late _Medicines medicines;
    late _Exporter exporter;
    late EmergencyCardCubit cubit;

    setUp(() {
      circles = CirclesFakeRepository();
      medicines = _Medicines();
      exporter = _Exporter();
      cubit = EmergencyCardCubit(
        MedicalFileUseCase(circles),
        MedicationsUseCase(medicines),
        ShareEmergencyCard(exporter),
        'circle-1',
      );
    });

    tearDown(() => cubit.close());

    test('starts in the loading state', () {
      expect(cubit.state.status, EmergencyCardStatus.loading);
      expect(cubit.state.card, isNull);
    });

    test('shows the card once it is read', () async {
      await cubit.load();

      expect(cubit.state.status, EmergencyCardStatus.ready);
      expect(cubit.state.card, CirclesFakeRepository.nouraCard);
      expect(cubit.state.card!.fullName, 'نورة العتيبي');
      expect(circles.emergencyCardReads, 1);
    });

    test('the age line reads the birth date from the medical file', () async {
      await cubit.load();

      expect(cubit.state.birthDate, DateTime(1954, 6, 5));
      expect(circles.medicalFileReads, 1);
    });

    test('a retry overtakes a read still on its way', () async {
      final Completer<Result<MedicalFile, Failure>> slow =
          Completer<Result<MedicalFile, Failure>>();
      circles.emergencyCard = const Error(NetworkFailure());
      circles.queuedFileReads.add(slow.future);
      final Future<void> first = cubit.load();
      circles.emergencyCard = Success(CirclesFakeRepository.nouraCard);
      await cubit.load();
      expect(cubit.state.status, EmergencyCardStatus.ready);

      slow.complete(Success(CirclesFakeRepository.nouraFile));
      await first;
      expect(cubit.state.status, EmergencyCardStatus.ready);
    });

    test(
      'the card shows without the age when the file cannot be read',
      () async {
        circles.medicalFile = const Error(NetworkFailure());

        await cubit.load();

        expect(cubit.state.status, EmergencyCardStatus.ready);
        expect(cubit.state.birthDate, isNull);
      },
    );

    test('every visit reads the card again', () async {
      await cubit.load();
      await cubit.load();

      expect(circles.emergencyCardReads, 2);
    });

    test('a failed read shows the reason and can be tried again', () async {
      circles.emergencyCard = const Error(NetworkFailure());
      await cubit.load();

      expect(cubit.state.status, EmergencyCardStatus.failure);
      expect(cubit.state.messageKey, 'error.network');
      expect(cubit.state.card, isNull);
      expect(cubit.state.sessionEnded, isFalse);

      circles.emergencyCard = Success(CirclesFakeRepository.nouraCard);
      await cubit.load();

      expect(cubit.state.status, EmergencyCardStatus.ready);
      expect(cubit.state.messageKey, isNull);
    });

    test('a person who left the circle is refused', () async {
      circles.emergencyCard = const Error(ForbiddenFailure());

      await cubit.load();

      expect(cubit.state.status, EmergencyCardStatus.failure);
      expect(cubit.state.messageKey, 'error.forbidden');
      expect(cubit.state.sessionEnded, isFalse);
    });

    test('an ended sign-in is told to the page', () async {
      circles.emergencyCard = const Error(SessionExpiredFailure());

      await cubit.load();

      expect(cubit.state.sessionEnded, isTrue);
    });

    group('sharing the card', () {
      final CardPicture picture = (
        png: Uint8List.fromList(<int>[1]),
        width: 10,
        height: 20,
      );

      test('sends the picture of the card once', () async {
        final Completer<CardPicture?> drawn = Completer<CardPicture?>();
        final Future<bool> first = cubit.share(drawn.future, 'بطاقة');
        expect(cubit.state.sharing, isTrue);

        await cubit.share(Future.value(picture), 'بطاقة');
        drawn.complete(picture);

        expect(await first, isTrue);
        expect(exporter.titles, <String>['بطاقة']);
        expect(cubit.state.sharing, isFalse);
      });

      test('says when the card was not shared', () async {
        exporter.answer = const Error(UnknownFailure());

        expect(await cubit.share(Future.value(picture), ''), isFalse);
        expect(await cubit.share(Future.value(), ''), isFalse);
      });
    });

    test('the medicines come with the card', () async {
      await cubit.load();

      expect(cubit.state.medicines.plans, isEmpty);
      expect(cubit.state.medicines.messageKey, isNull);
    });

    test('the card stays when only its medicines cannot be read', () async {
      medicines.plans = const Error(NetworkFailure());
      await cubit.load();

      expect(cubit.state.status, EmergencyCardStatus.ready);
      expect(cubit.state.medicines.messageKey, 'error.network');

      medicines.plans = const Success(<MedicationPlan>[]);
      await cubit.loadMedicines();

      expect(cubit.state.medicines.plans, isEmpty);
      expect(cubit.state.medicines.messageKey, isNull);
      expect(circles.emergencyCardReads, 1);
    });
  });
}

class _Exporter extends Fake implements EmergencyCardExporter {
  final List<String> titles = <String>[];
  Result<void, Failure> answer = const Success(null);

  @override
  Future<Result<void, Failure>> share(CardPicture picture, String title) async {
    titles.add(title);
    return answer;
  }
}

class _Medicines extends Fake implements MedicationsRepository {
  Result<List<MedicationPlan>, Failure> plans = const Success(
    <MedicationPlan>[],
  );

  @override
  Future<Result<List<MedicationPlan>, Failure>> getPlans(
    String circleId,
  ) async => plans;
}
