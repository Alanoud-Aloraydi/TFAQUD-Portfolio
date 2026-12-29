import 'package:app/features/simplified_mode/domain/entities/simplified_reading.dart';
import 'package:app/features/simplified_mode/domain/repositories/simplified_settings_store.dart';

class SimplifiedSettings {
  const SimplifiedSettings(this._store);

  final SimplifiedSettingsStore _store;

  Future<SimplifiedTextSize> textSize() => _store.textSize();

  Future<void> saveTextSize(SimplifiedTextSize size) =>
      _store.saveTextSize(size);
}
