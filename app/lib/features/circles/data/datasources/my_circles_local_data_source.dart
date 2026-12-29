import 'package:get_storage/get_storage.dart';

class MyCirclesLocalDataSource {
  MyCirclesLocalDataSource(this._storage);

  final GetStorage _storage;

  String? selectedCircle(String accountId) =>
      _storage.read<String>('home.selected_circle.$accountId');

  Future<void> selectCircle(String accountId, String circleId) =>
      _storage.write('home.selected_circle.$accountId', circleId);
}
