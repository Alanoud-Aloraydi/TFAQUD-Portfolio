import 'package:app/core/errors/failure.dart';
import 'package:app/features/circles/domain/entities/card_picture.dart';
import 'package:app/features/circles/domain/repositories/emergency_card_exporter.dart';
import 'package:multiple_result/multiple_result.dart';

class ShareEmergencyCard {
  const ShareEmergencyCard(this._exporter);

  final EmergencyCardExporter _exporter;

  Future<Result<void, Failure>> call(CardPicture picture, String title) =>
      _exporter.share(picture, title);
}
