import 'package:equatable/equatable.dart';

class MedicalProfileDraft extends Equatable {
  const MedicalProfileDraft({this.bloodType, this.conditions, this.allergies});

  final String? bloodType;
  final ConditionsDraft? conditions;
  final AllergiesDraft? allergies;

  @override
  List<Object?> get props => [bloodType, conditions, allergies];
}

class ConditionsDraft extends Equatable {
  const ConditionsDraft.none()
    : answer = ListAnswer.none,
      codes = const <String>[],
      other = null;

  const ConditionsDraft.listed({required this.codes, this.other})
    : answer = ListAnswer.listed;

  final ListAnswer answer;

  final List<String> codes;

  final String? other;

  @override
  List<Object?> get props => [answer, codes, other];
}

class AllergiesDraft extends Equatable {
  const AllergiesDraft.none()
    : answer = ListAnswer.none,
      medication = const <String>[],
      otherMedication = null,
      food = const <String>[],
      otherFood = null;

  const AllergiesDraft.listed({
    this.medication = const <String>[],
    this.otherMedication,
    this.food = const <String>[],
    this.otherFood,
  }) : answer = ListAnswer.listed;

  final ListAnswer answer;
  final List<String> medication;
  final String? otherMedication;
  final List<String> food;
  final String? otherFood;

  @override
  List<Object?> get props => [
    answer,
    medication,
    otherMedication,
    food,
    otherFood,
  ];
}

enum ListAnswer { none, listed }

enum MedicalGap { bloodType, conditions, allergies }
