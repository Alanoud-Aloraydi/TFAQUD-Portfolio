import 'package:app/features/home/presentation/cubit/clinical_data_loader.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('occurrenceWindow', () {
    test('runs from two days back to a month ahead, in calendar days', () {
      final window = occurrenceWindow(DateTime(2026, 11, 10));

      expect(window.from, DateTime(2026, 11, 8));
      expect(window.to, DateTime(2026, 12, 10));
    });

    test('crosses month and year ends and a clock change', () {
      expect(
        occurrenceWindow(DateTime(2026, 1, 1)).from,
        DateTime(2025, 12, 30),
      );
      expect(
        occurrenceWindow(DateTime(2026, 12, 15)).to,
        DateTime(2027, 1, 14),
      );
      expect(
        occurrenceWindow(DateTime(2026, 3, 29)).from,
        DateTime(2026, 3, 27),
      );
      expect(occurrenceWindow(DateTime(2026, 3, 29)).to, DateTime(2026, 4, 28));
    });
  });
}
