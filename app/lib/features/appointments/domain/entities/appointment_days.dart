library;

List<DateTime> withMainDay(List<DateTime> days, DateTime chosen) => <DateTime>[
  chosen,
  ...days.skip(1).where((DateTime day) => day != chosen),
];

List<DateTime> withAddedDay(List<DateTime> days, DateTime chosen) {
  if (days.contains(chosen)) return days;
  if (days.isEmpty) return <DateTime>[chosen];
  return <DateTime>[
    days.first,
    ...(<DateTime>[...days.skip(1), chosen]..sort()),
  ];
}

DateTime? dayAfterLast(List<DateTime> days) => days.isEmpty
    ? null
    : days
          .reduce((DateTime a, DateTime b) => a.isAfter(b) ? a : b)
          .add(const Duration(days: 1));
