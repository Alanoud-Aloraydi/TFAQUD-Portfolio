abstract interface class DoseRetentionStore {
  Future<DateTime?> settled(String circleId);

  Future<void> settle(String circleId, DateTime through);
}
