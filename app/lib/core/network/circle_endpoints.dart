abstract final class CircleEndpoints {
  static const String selfCircle = '/circles/self';
  static const String patientCircle = '/circles/patient-without-account';

  static String circle(String circleId) => '/circles/$circleId';
  static String circleInvitations(String circleId) =>
      '${circle(circleId)}/invitations';
  static String circleInvitation(String circleId, String invitationId) =>
      '${circleInvitations(circleId)}/$invitationId';
  static String resendCircleInvitation(String circleId, String invitationId) =>
      '${circleInvitation(circleId, invitationId)}/resend';
  static String leaveCircle(String circleId) => '${circle(circleId)}/leave';
  static String circleMember(String circleId, String accountId) =>
      '${circle(circleId)}/members/$accountId';

  static String circleLeader(String circleId) => '${circle(circleId)}/leader';

  static String taskSnoozes(String circleId) =>
      '${circle(circleId)}/task-snoozes';
  static String medicalProfile(String circleId) =>
      '${circle(circleId)}/medical-profile';
  static String circlePatient(String circleId) => '${circle(circleId)}/patient';
  static String patientPhoto(String circleId) =>
      '${circlePatient(circleId)}/photo';
  static String patientAvatar(String circleId) =>
      '${circlePatient(circleId)}/avatar';
  static String memberPhoto(String circleId, String accountId) =>
      '${circle(circleId)}/members/$accountId/photo';
  static String emergencyContacts(String circleId) =>
      '${circle(circleId)}/emergency-contacts';
  static String emergencyContact(String circleId, String contactId) =>
      '${emergencyContacts(circleId)}/$contactId';
  static String emergencyCard(String circleId) =>
      '${circle(circleId)}/emergency-card';

  static String prayerTimes(String circleId) =>
      '/circles/$circleId/prayer-times';
}

abstract final class CircleRequestEndpoints {
  static const String circleRequests = '/circle-requests';
  static const String invitations = '/invitations';

  static const String previousNotifications = '/notifications/previous';

  static String circleRequest(String id) => '$circleRequests/$id';
  static String respondCircleRequest(String id) =>
      '${circleRequest(id)}/respond';
  static String completeCircleRequest(String id) =>
      '${circleRequest(id)}/complete';

  static String respondInvitation(String id) => '$invitations/$id/respond';
}
