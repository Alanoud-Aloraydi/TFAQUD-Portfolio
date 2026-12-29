import 'package:app/features/circles/data/models/my_circles_model.dart';
import 'package:app/core/network/api_endpoints.dart';
import 'package:app/core/network/dio_client.dart';

abstract class BaseMyCirclesRemoteDataSource {
  Future<MyCirclesModel> getMyCircles();
}

class MyCirclesRemoteDataSource implements BaseMyCirclesRemoteDataSource {
  MyCirclesRemoteDataSource(this._client);

  final DioClient _client;

  @override
  Future<MyCirclesModel> getMyCircles() async {
    final response = await _client.get(ApiEndpoints.home);
    return MyCirclesModel.fromJson(response.data as Map<String, dynamic>);
  }
}
