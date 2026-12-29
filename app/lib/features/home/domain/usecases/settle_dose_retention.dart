import 'package:app/features/home/domain/repositories/dose_retention_store.dart';

/// Remembers the last day the person was warned about before its doses go
class SettleDoseRetention {
  const SettleDoseRetention(this._store);

  final DoseRetentionStore _store;

  Future<DateTime?> settled(String circleId) => _store.settled(circleId);

  Future<void> call(String circleId, DateTime through) =>
      _store.settle(circleId, through);
}
