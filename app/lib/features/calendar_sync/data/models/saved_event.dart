class SavedEvent {
  const SavedEvent(
    this.id, {
    this.title,
    this.start,
    this.until,
    this.calendar,
  });

  final String id;
  final String? title;
  final DateTime? start;
  final DateTime? until;
  final String? calendar;

  static SavedEvent? fromJson(Object? value) {
    if (value is String) return SavedEvent(value);
    if (value is! Map<String, dynamic>) return null;
    final Object? id = value['id'];
    final Object? title = value['title'];
    final Object? start = value['start'];
    final Object? until = value['until'];
    final Object? calendar = value['calendar'];
    if (id is! String) return null;
    return SavedEvent(
      id,
      title: title is String ? title : null,
      start: start is String ? DateTime.tryParse(start) : null,
      until: until is String ? DateTime.tryParse(until) : null,
      calendar: calendar is String ? calendar : null,
    );
  }

  Map<String, String> toJson() => <String, String>{
    'id': id,
    'title': ?title,
    'start': ?start?.toIso8601String(),
    'until': ?until?.toIso8601String(),
    'calendar': ?calendar,
  };
}
