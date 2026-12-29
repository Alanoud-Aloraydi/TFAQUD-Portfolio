import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:equatable/equatable.dart';

enum HomeStatus { loading, ready, failure, signIn, onboarding }

class HomeState extends Equatable {
  const HomeState({
    this.status = HomeStatus.loading,
    this.data,
    this.selectedCircleId,
    this.messageKey,
  });

  final HomeStatus status;
  final MyCircles? data;
  final String? selectedCircleId;
  final String? messageKey;

  CareCircleSummary? get selectedCircle => data?.circles
      .where((circle) => circle.id == selectedCircleId)
      .firstOrNull;

  @override
  List<Object?> get props => [status, data, selectedCircleId, messageKey];
}
