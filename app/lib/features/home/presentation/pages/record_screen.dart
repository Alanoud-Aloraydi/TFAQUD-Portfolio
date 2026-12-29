import 'package:app/features/home/presentation/widgets/home_category_control.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import 'package:app/features/appointments/presentation/widgets/appointment_record_section.dart';
import 'package:app/features/measurements/presentation/widgets/measurement_reading_sheet.dart';
import 'package:app/features/measurements/presentation/widgets/measurement_record_section.dart';
import 'package:app/features/medications/presentation/widgets/medication_history_section.dart';
import 'package:app/core/widgets/layout/fading_branches.dart';
import 'package:app/features/home/presentation/widgets/record_header.dart';
import 'package:app/features/medications/presentation/cubit/medications_cubit.dart';
import 'package:app/features/home/presentation/widgets/selected_circle_builder.dart';

class RecordScreen extends StatefulWidget {
  const RecordScreen({super.key});

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen>
    with HomeCategorySelection<RecordScreen> {
  @override
  Widget build(BuildContext context) {
    return SelectedCircleBuilder(
      builder: (context, circle) =>
          BlocBuilder<MedicationsCubit, MedicationsState>(
            builder: (context, state) {
              final header = RecordHeader(
                circleId: circle.id,
                category: category,
                onChanged: selectCategory,
              );
              return FadingBranches(
                currentIndex: category.index,
                children: [
                  MedicationHistorySection(
                    circleId: circle.id,
                    header: header,
                    canManage: circle.canManageMedications,
                  ),
                  MeasurementRecordSection(
                    circleId: circle.id,
                    header: header,
                    onAddReading: circle.canRecord
                        ? () => showMeasurementReadingSheet(context)
                        : null,
                  ),
                  AppointmentRecordSection(
                    circleId: circle.id,
                    header: header,
                    canManage: circle.canManageAppointments,
                  ),
                ],
              );
            },
          ),
    );
  }
}
