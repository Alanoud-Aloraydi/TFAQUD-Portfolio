import 'package:app/core/utils/arabic_digits.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';

const double maxDose = 999;

double doseStep(DoseUnit unit) => switch (unit) {
  DoseUnit.tablet || DoseUnit.milliliter => 0.5,
  _ => 1,
};

double? typedDose(String text) =>
    double.tryParse(ArabicDigits.toWesternDecimal(text.trim()));

double steppedDose(double? current, int direction, double step) {
  final double raw = (current ?? 0) + direction * step;
  return ((raw / step).round() * step).clamp(step, maxDose);
}
