import 'package:app/core/utils/watched.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tells each new value at once and stays quiet on the same one', () {
    final WatchedValue<int> watched = WatchedValue<int>(1);
    final List<int> heard = <int>[];
    watched.changes.listen(heard.add);

    watched.value = 1;
    watched.value = 2;

    expect(heard, <int>[2]);
    expect(watched.value, 2);
  });
}
