import 'package:app/features/onboarding/domain/repositories/welcome_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';

class IntroMemory implements WelcomeMemory {
  static const String _key = 'intro_seen';

  /// False when the storage cannot be read since showing the welcome again is the safe side
  @override
  Future<bool> seen() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_key) ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> markSeen() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key, true);
    } catch (_) {}
  }
}
