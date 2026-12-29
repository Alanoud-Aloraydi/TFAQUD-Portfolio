import 'package:app/core/errors/failure.dart';

export 'package:app/features/circles/domain/entities/circle_inbox.dart';

class TooManyContactsFailure extends Failure {
  const TooManyContactsFailure() : super('circles.too_many_contacts');
}

class DuplicateContactFailure extends Failure {
  const DuplicateContactFailure() : super('circles.duplicate_contact');
}

class PatientChoiceRequiredFailure extends Failure {
  const PatientChoiceRequiredFailure()
    : super('circles.patient_choice_required');
}

class LastManagerFailure extends Failure {
  const LastManagerFailure() : super('circles.last_manager');
}

class AlreadyHasCircleFailure extends Failure {
  const AlreadyHasCircleFailure() : super('circles.already_has_circle');
}

class TooManyCirclesFailure extends Failure {
  const TooManyCirclesFailure() : super('circles.too_many_circles');
}

class ProfileIncompleteFailure extends Failure {
  const ProfileIncompleteFailure() : super('circles.profile_incomplete');
}

class ModeConflictFailure extends Failure {
  const ModeConflictFailure() : super('circles.mode_conflict');
}

class SelfInvitationFailure extends Failure {
  const SelfInvitationFailure() : super('circle_overview.self_invitation');
}

class AlreadyManagerFailure extends Failure {
  const AlreadyManagerFailure() : super('circle_overview.already_manager');
}

class InvitationUnavailableFailure extends Failure {
  const InvitationUnavailableFailure()
    : super('circle_overview.invitation_unavailable');
}

class LeaveDeletesCircleFailure extends Failure {
  const LeaveDeletesCircleFailure()
    : super('circle_overview.leave_deletes_circle');
}
