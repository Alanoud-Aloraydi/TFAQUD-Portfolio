import 'package:app/features/home/domain/repositories/dose_retention_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DoseRetentionMemory implements DoseRetentionStore {
  const DoseRetentionMemory();

  static String _key(String circleId) => 'dose_retention_settled_$circleId';

  @override
  Future<DateTime?> settled(String circleId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? day = prefs.getString(_key(circleId));
    return day == null ? null : DateTime.tryParse(day);
  }

  @override
  Future<void> settle(String circleId, DateTime through) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final DateTime day = DateTime(through.year, through.month, through.day);
    await prefs.setString(_key(circleId), day.toIso8601String());
  }
}
