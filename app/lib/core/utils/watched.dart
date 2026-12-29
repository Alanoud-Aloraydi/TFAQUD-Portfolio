import 'dart:async';

// A value any layer can follow without knowing Flutter
abstract interface class Watched<T> {
  T get value;

  Stream<T> get changes;
}

class WatchedValue<T> implements Watched<T> {
  WatchedValue(this._value);

  T _value;
  final StreamController<T> _changes = StreamController<T>.broadcast(
    sync: true,
  );

  @override
  T get value => _value;

  set value(T next) {
    if (next == _value) return;
    _value = next;
    _changes.add(next);
  }

  @override
  Stream<T> get changes => _changes.stream;
}
