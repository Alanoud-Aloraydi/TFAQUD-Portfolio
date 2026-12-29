import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  final String messageKey;

  const Failure([this.messageKey = 'error.unknown']);

  @override
  List<Object?> get props => [messageKey];
}
