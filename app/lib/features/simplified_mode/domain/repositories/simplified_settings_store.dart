import 'package:app/features/simplified_mode/domain/entities/simplified_reading.dart';

abstract class SimplifiedSettingsStore {
  Future<SimplifiedTextSize> textSize();

  Future<void> saveTextSize(SimplifiedTextSize size);
}
