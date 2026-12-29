import 'package:app/features/home/domain/usecases/settle_dose_retention.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

typedef DoseRetentionRead = ({bool read, DateTime? settled});

class DoseRetentionCubit extends Cubit<DoseRetentionRead> {
  DoseRetentionCubit(this._settle, this.circleId)
    : super((read: false, settled: null));

  final SettleDoseRetention _settle;
  final String circleId;

  Future<void> load() async {
    final DateTime? settled = await _settle.settled(circleId);
    if (!isClosed) emit((read: true, settled: settled));
  }

  Future<void> settle(DateTime through) async {
    emit((read: true, settled: through));
    await _settle(circleId, through);
  }
}
