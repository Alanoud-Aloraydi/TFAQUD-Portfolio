import 'package:app/core/navigation/care_item_routes.dart';
import 'package:app/features/medications/domain/entities/dose_occurrence.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

void openMedication(
  BuildContext context,
  String circleId,
  DoseOccurrence occurrence,
  bool canManage,
) {
  context.push(
    CareItemRoutes.medicationDetails(circleId, occurrence.planId),
    extra: canManage,
  );
}
