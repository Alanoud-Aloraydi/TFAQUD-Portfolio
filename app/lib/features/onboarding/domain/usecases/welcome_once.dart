import 'package:app/features/onboarding/domain/repositories/welcome_memory.dart';

/// The welcome pages open once on a phone
class WelcomeOnce {
  const WelcomeOnce(this._memory);

  final WelcomeMemory _memory;

  Future<bool> seen() => _memory.seen();

  Future<void> markSeen() => _memory.markSeen();
}
