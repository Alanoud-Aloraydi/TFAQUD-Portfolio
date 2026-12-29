import 'package:flutter/foundation.dart';

class TapFocus extends ChangeNotifier {
  TapFocus({DateTime Function()? now}) : _now = now ?? DateTime.now;

  static final TapFocus instance = TapFocus();

  static const Duration waitFor = Duration(minutes: 2);

  final DateTime Function() _now;
  String? _key;
  DateTime? _at;
  bool _claimed = false;

  String? get key => _key;

  String? get waiting {
    final DateTime? at = _at;
    if (_claimed || at == null || _now().difference(at) > waitFor) return null;
    return _key;
  }

  void show(String? key) {
    _key = key;
    _at = _now();
    _claimed = false;
    notifyListeners();
  }

  bool claim(String key) {
    if (waiting != key) return false;
    _claimed = true;
    return true;
  }
}
