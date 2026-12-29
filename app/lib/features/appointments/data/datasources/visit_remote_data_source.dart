import 'dart:typed_data';

import 'package:app/core/network/appointment_endpoints.dart';
import 'package:app/core/network/dio_client.dart';
import 'package:app/core/network/private_files.dart';
import 'package:dio/dio.dart';

class VisitRemoteDataSource {
  VisitRemoteDataSource(this._client, this._files);

  final DioClient _client;
  final PrivateFiles _files;

  Future<Map<String, dynamic>> get(String circleId, String id) async {
    final response = await _client.get(
      AppointmentEndpoints.appointmentVisit(circleId, id),
    );
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> save(
    String circleId,
    String id,
    Map<String, dynamic> data,
  ) async {
    final response = await _client.put(
      AppointmentEndpoints.appointmentVisit(circleId, id),
      data: data,
    );
    return response.data as Map<String, dynamic>;
  }

  Future<Uint8List> audio(String circleId, String id) async {
    final PrivateFile file = await _files.read(
      AppointmentEndpoints.appointmentVisitAudio(circleId, id),
    );
    return file.bytes!;
  }

  Future<Map<String, dynamic>> saveAudio(
    String circleId,
    String id,
    Uint8List bytes,
  ) async {
    final response = await _client.dio.put<Map<String, dynamic>>(
      AppointmentEndpoints.appointmentVisitAudio(circleId, id),
      data: Stream.value(bytes),
      options: Options(
        contentType: 'audio/mp4',
        headers: {Headers.contentLengthHeader: bytes.length},
      ),
    );
    return response.data!;
  }

  Future<Map<String, dynamic>> removeAudio(String circleId, String id) async {
    final response = await _client.delete(
      AppointmentEndpoints.appointmentVisitAudio(circleId, id),
    );
    return response.data as Map<String, dynamic>;
  }
}
