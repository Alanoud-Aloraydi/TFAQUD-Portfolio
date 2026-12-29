import 'dart:async';

class CoalescingRunner {
  CoalescingRunner(this._job);

  final Future<void> Function() _job;
  Future<void>? _running;

  Future<void>? _queued;
  bool _dropped = false;

  Future<void> run() {
    final Future<void>? running = _running;
    if (running == null) {
      final Future<void> started = _job().whenComplete(() => _running = null);
      _running = started;
      return started;
    }
    // The running job's failure belongs to its own callers
    _dropped = false;
    return _queued ??= running.then<void>((_) {}, onError: (Object _) {}).then((
      _,
    ) {
      _queued = null;
      if (!_dropped) return run();
      _dropped = false;
    });
  }

  void dropPending() {
    if (_queued != null) _dropped = true;
  }
}
