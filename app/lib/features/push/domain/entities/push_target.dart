bool opensBell(String? kind, String? item) => switch (kind) {
  'invitation' || 'circle_request' || 'request_superseded' => true,
  'request_answer' => item != null,
  _ => false,
};
