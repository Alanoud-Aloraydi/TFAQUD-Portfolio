class Routes {
  Routes._();

  static const String splash = '/';
  static const String emailLater = '/?email=later';
  static const String today = '/today';
  static const String plan = '/plan';
  static const String record = '/record';
  static const String circle = '/circle';
  static const String account = '/account';
  static const String accountEdit = '/account/edit';
  static const String notifications = '/notifications';
  static const String gallery = '/gallery';

  static const String auth = '/auth';
  static const String authLogin = '/auth/login';
  static const String authCode = '/auth/code';

  static const String agreement = '/agreement';
  static const String addEmail = '/add-email';
  static const String addEmailCode = '/add-email/code';

  static const String onboarding = '/onboarding';

  static const String onboardingStart = '/onboarding/start';

  static const String addCircle = '/circles/new';
  static const String home = '/home';

  static const String createSelfCircle = '/circles/new/self';

  static const String createPatientCircle = '/circles/new/patient';

  static const String requestPatient = '/circles/new/request';

  static const String replyRequest = '/notifications/request';
  static const String completeRequest = '/circles/complete';

  static String medicalFile(String circleId) =>
      '/circle/$circleId/medical-file';
  static String medicalFileEdit(String circleId) =>
      '/circle/$circleId/medical-file/edit';
  static String emergencyCard(String circleId) =>
      '/circle/$circleId/emergency-card';

  static const String simplifiedMode = '/simplifiedMode';
  static const String simplifiedSchedule = '/simplifiedMode/schedule';
  static const String simplifiedReminder = '/simplifiedMode/reminder';
  static const String simplifiedSnooze = '/simplifiedMode/snooze';
  static const String simplifiedSkip = '/simplifiedMode/skip';
  static const String simplifiedDone = '/simplifiedMode/done';
  static const String simplifiedAccount = '/simplifiedMode/account';
  static const String simplifiedAccountName = '/simplifiedMode/account/name';
  static const String simplifiedMeasurePath =
      '/simplifiedMode/:circleId/measure';

  static String simplifiedMeasure(String circleId) =>
      '/simplifiedMode/$circleId/measure';
  static String simplifiedMedicalFile(String circleId) =>
      '/simplifiedMode/$circleId/medical-file';
  static String simplifiedMedicalFileEdit(String circleId) =>
      '/simplifiedMode/$circleId/medical-file/edit';
  static String simplifiedEmergencyCard(String circleId) =>
      '/simplifiedMode/$circleId/emergency-card';
}
