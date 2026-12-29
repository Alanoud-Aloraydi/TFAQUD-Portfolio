class CodeRequest {
  const CodeRequest({
    required this.verificationId,
    required this.resendAfterSeconds,
  });

  final String verificationId;
  final int resendAfterSeconds;
}
