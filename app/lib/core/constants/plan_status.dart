enum PlanStatus {
  active,

  scheduled,

  completed,

  stopped;

  String get labelKey => 'plan_status.$name';
}
