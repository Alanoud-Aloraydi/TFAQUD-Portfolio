enum CircleAppMode {
  simplified,
  detailed;

  /// A missing or unrecognized value stays detailed since older accounts had only that mode
  static CircleAppMode parse(String? value) =>
      value == 'simplified' ? CircleAppMode.simplified : CircleAppMode.detailed;
}
