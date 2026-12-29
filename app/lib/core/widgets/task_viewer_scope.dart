import 'package:app/core/utils/appointment_audience.dart';
import 'package:flutter/widgets.dart';

class TaskViewerScope extends InheritedWidget {
  const TaskViewerScope({
    super.key,
    required this.accountId,
    required this.isPatient,
    this.standsIn = false,
    required super.child,
  });

  final String accountId;

  final bool isPatient;

  final bool standsIn;

  static TaskViewerScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TaskViewerScope>();

  bool goesWith(Iterable<String> companionIds) => goesToAppointment(
    isPatient: isPatient,
    viewerId: accountId,
    companionIds: companionIds,
    standsIn: standsIn,
  );

  @override
  bool updateShouldNotify(TaskViewerScope oldWidget) =>
      accountId != oldWidget.accountId ||
      isPatient != oldWidget.isPatient ||
      standsIn != oldWidget.standsIn;
}
