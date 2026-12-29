const List<int> weekOrder = <int>[6, 7, 1, 2, 3, 4, 5];

final Set<int> allWeekdays = Set<int>.unmodifiable(weekOrder);

bool isEveryDay(Iterable<int> days) => days.toSet().length == weekOrder.length;

Set<int> toggleWeekday(Set<int> current, int day) {
  if (isEveryDay(current)) return <int>{day};
  final Set<int> next = <int>{...current};
  if (!next.remove(day)) next.add(day);
  return next;
}
