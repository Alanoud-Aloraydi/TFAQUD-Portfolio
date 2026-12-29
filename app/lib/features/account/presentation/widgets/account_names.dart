import 'package:app/features/circles/domain/entities/account_summary.dart';
import 'package:flutter/material.dart';

/// The three names being typed in either mode
class AccountNames {
  final TextEditingController first = TextEditingController();
  final TextEditingController last = TextEditingController();
  final TextEditingController display = TextEditingController();

  bool _filled = false;
  bool _showMissing = false;

  // Only once so a later load keeps what was typed
  void fill(AccountSummary? account) {
    if (_filled || account == null) return;
    first.text = account.firstName;
    last.text = account.lastName;
    display.text = account.displayName;
    _filled = true;
  }

  bool isMissing(TextEditingController name) => _showMissing && _isEmpty(name);

  /// Whether all three are typed and marks the empty ones when not
  bool check() {
    final bool complete = !<TextEditingController>[
      first,
      last,
      display,
    ].any(_isEmpty);
    if (!complete) _showMissing = true;
    return complete;
  }

  static bool _isEmpty(TextEditingController name) => name.text.trim().isEmpty;

  void dispose() {
    first.dispose();
    last.dispose();
    display.dispose();
  }
}
