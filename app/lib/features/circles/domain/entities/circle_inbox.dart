import 'package:app/core/errors/failure.dart';
import 'package:app/features/circles/domain/entities/new_circle_request.dart';
import 'package:app/features/circles/domain/entities/previous_notification.dart';
import 'package:app/features/circles/domain/entities/received_circle_request.dart';
import 'package:equatable/equatable.dart';

class CircleInbox extends Equatable {
  CircleInbox({
    required List<SentCircleRequest> sent,
    required List<ReceivedCircleRequest> received,
    required List<ReceivedInvitation> invitations,
    List<PreviousNotification> previous = const <PreviousNotification>[],
  }) : sent = List<SentCircleRequest>.unmodifiable(sent),
       received = List<ReceivedCircleRequest>.unmodifiable(received),
       invitations = List<ReceivedInvitation>.unmodifiable(invitations),
       previous = List<PreviousNotification>.unmodifiable(previous);

  const CircleInbox.empty()
    : sent = const <SentCircleRequest>[],
      received = const <ReceivedCircleRequest>[],
      invitations = const <ReceivedInvitation>[],
      previous = const <PreviousNotification>[];

  final List<SentCircleRequest> sent;

  final List<ReceivedCircleRequest> received;
  final List<ReceivedInvitation> invitations;

  final List<PreviousNotification> previous;

  int get needsReply => received.length + invitations.length;

  @override
  List<Object?> get props => [sent, received, invitations, previous];
}

class SelfRequestFailure extends Failure {
  const SelfRequestFailure() : super('circles.self_request');
}

class PatientHasCircleFailure extends Failure {
  const PatientHasCircleFailure() : super('circles.patient_has_circle');
}

class RequestUnavailableFailure extends Failure {
  const RequestUnavailableFailure() : super('circles.request_unavailable');
}

class AcceptedRequestExistsFailure extends Failure {
  const AcceptedRequestExistsFailure()
    : super('circles.accepted_request_exists');
}

class ReplyModeConflictFailure extends Failure {
  const ReplyModeConflictFailure() : super('circles.reply_mode_conflict');
}
