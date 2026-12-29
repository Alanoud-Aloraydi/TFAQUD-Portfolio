import 'package:app/core/errors/failure.dart';
import 'package:app/features/circles/domain/entities/card_picture.dart';
import 'package:multiple_result/multiple_result.dart';

abstract interface class EmergencyCardExporter {
  Future<Result<void, Failure>> share(CardPicture picture, String title);
}
