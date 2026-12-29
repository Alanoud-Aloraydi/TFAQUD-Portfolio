abstract class PlanLimits {
  PlanLimits._();

  static const int minMissedAfterMinutes = 5;
  static const int maxMissedAfterMinutes = 360;
  static const int defaultMissedAfterMinutes = 60;

  static bool isValidMissedAfter(int? minutes) =>
      minutes != null &&
      minutes >= minMissedAfterMinutes &&
      minutes <= maxMissedAfterMinutes;
}
