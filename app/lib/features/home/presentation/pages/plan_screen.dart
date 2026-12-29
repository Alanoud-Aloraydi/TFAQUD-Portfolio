import 'package:app/features/home/presentation/widgets/home_category_control.dart';
import 'package:app/core/widgets/layout/fading_branches.dart';
import 'package:app/core/localization/care_voice.dart';
import 'package:app/core/widgets/layout/large_title.dart';
import 'package:app/core/widgets/patient_clock_scope.dart';
import 'package:app/features/appointments/domain/entities/appointment_group.dart';
import 'package:app/features/appointments/presentation/cubit/appointments_cubit.dart';
import 'package:app/features/appointments/presentation/widgets/appointment_record_section.dart';
import 'package:app/features/home/presentation/widgets/selected_circle_builder.dart';
import 'package:app/features/measurements/presentation/cubit/measurement_plans_cubit.dart';
import 'package:app/features/measurements/presentation/widgets/measurement_record_first.dart';
import 'package:app/features/medications/domain/entities/medication_plan.dart';
import 'package:app/features/medications/presentation/cubit/medications_cubit.dart';
import 'package:app/features/medications/presentation/widgets/medication_history_section.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key});

  @override
  State<PlanScreen> createState() => _PlanPageState();
}

class _PlanPageState extends State<PlanScreen>
    with HomeCategorySelection<PlanScreen> {
  @override
  Widget build(BuildContext context) {
    return SelectedCircleBuilder(
      builder: (context, circle) =>
          BlocBuilder<MedicationsCubit, MedicationsState>(
            builder: (context, state) {
              final header = PlanHeader(
                circleId: circle.id,
                medicationPlans: state.plans,
                category: category,
                onChanged: selectCategory,
              );
              return FadingBranches(
                currentIndex: category.index,
                children: [
                  MedicationPlansSection(
                    circleId: circle.id,
                    canManage: circle.canManageMedications,
                    header: header,
                  ),
                  MeasurementPlanSection(
                    circleId: circle.id,
                    canManage: circle.canManageMeasurements,
                    header: header,
                  ),
                  AppointmentPlanSection(
                    circleId: circle.id,
                    canManage: circle.canManageAppointments,
                    header: header,
                  ),
                ],
              );
            },
          ),
    );
  }
}

class PlanHeader extends StatelessWidget {
  const PlanHeader({
    super.key,
    required this.circleId,
    required this.medicationPlans,
    required this.category,
    required this.onChanged,
  });

  final String circleId;
  final List<MedicationPlan> medicationPlans;
  final HomeCategory category;
  final ValueChanged<HomeCategory> onChanged;

  @override
  Widget build(BuildContext context) {
    final clock = PatientClockScope.of(context);
    final today = clock.today();
    final count = medicationPlans
        .where((plan) => !plan.isPreviousOn(today))
        .length;
    final measurements = context
        .watch<MeasurementPlansCubit>()
        .state
        .plans
        .where((plan) => plan.stoppedAt == null)
        .length;
    final appointments = upcomingBookings(
      context.watch<AppointmentsCubit>().state.appointments,
      clock.now(),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LargeTitle(
          title: context.tr('tab.plan'),
          subtitle: CareVoice.tr(
            context,
            circleId,
            'medications.plan_subtitle',
          ),
        ),
        HomeCategoryControl(
          counts: {
            HomeCategory.medications: count,
            HomeCategory.measurements: measurements,
            HomeCategory.appointments: appointments,
          },
          selected: category,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
