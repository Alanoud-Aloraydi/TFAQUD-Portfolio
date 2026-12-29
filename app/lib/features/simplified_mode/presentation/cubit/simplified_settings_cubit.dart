import 'package:app/features/simplified_mode/domain/entities/simplified_reading.dart';
import 'package:app/features/simplified_mode/domain/usecases/simplified_settings.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SimplifiedSettingsCubit extends Cubit<SimplifiedSettingsState> {
  SimplifiedSettingsCubit(this._settings)
    : super(const SimplifiedSettingsState());

  final SimplifiedSettings _settings;

  Future<void> load() async {
    final SimplifiedTextSize textSize = await _settings.textSize();
    if (isClosed) return;
    emit(SimplifiedSettingsState(textSize: textSize, loaded: true));
  }

  Future<void> setTextSize(SimplifiedTextSize value) async {
    emit(state.copyWith(textSize: value));
    await _settings.saveTextSize(value);
  }
}

class SimplifiedSettingsState extends Equatable {
  const SimplifiedSettingsState({
    this.textSize = SimplifiedTextSize.normal,
    this.loaded = false,
  });

  final SimplifiedTextSize textSize;

  final bool loaded;

  SimplifiedSettingsState copyWith({SimplifiedTextSize? textSize}) {
    return SimplifiedSettingsState(
      textSize: textSize ?? this.textSize,
      loaded: loaded,
    );
  }

  @override
  List<Object?> get props => [textSize, loaded];
}
