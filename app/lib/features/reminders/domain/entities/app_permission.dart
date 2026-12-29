enum AppPermission {
  // Never asked yet so asking still shows the system's question
  notAsked,

  granted,

  // On iOS the calendar can be «Add Only»: the app writes events
  partial,

  // iOS asks only once so the person must change it in Settings
  denied;

  bool get usable => this == granted || this == partial;

  bool get askable => this == notAsked || this == partial;
}
