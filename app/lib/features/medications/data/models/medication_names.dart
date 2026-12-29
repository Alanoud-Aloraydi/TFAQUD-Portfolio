import 'package:app/core/network/api_names.dart';
import 'package:app/features/medications/domain/entities/medication_schedule.dart';

extension DoseUnitName on DoseUnit {
  String get unitName => this == DoseUnit.milliliter ? 'mL' : name;
}

DoseUnit doseUnitOf(Object? name) =>
    DoseUnit.values.firstWhere((unit) => unit.unitName == name);

StrengthUnit strengthUnitOf(Object? symbol) =>
    StrengthUnit.values.firstWhere((unit) => unit.symbol == symbol);

DoseSkipReason? doseSkipReasonOf(Object? name) => DoseSkipReason.values
    .optionalByApiName(name, unknown: DoseSkipReason.other);
