import 'package:app/features/circles/domain/usecases/medical_file_use_case.dart';
import 'package:app/core/widgets/overlays/glass_menu_route.dart';
import 'package:app/features/home/domain/usecases/export_record.dart';
import 'package:app/features/home/presentation/cubit/record_export_cubit.dart';
import 'package:app/features/home/presentation/widgets/record_export_sheet_body.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

Future<void> showRecordExportSheet(
  BuildContext context, {
  required String circleId,
}) => showGlassSheet<void>(
  context,
  title: context.tr('record_export.title'),
  message: context.tr('record_export.subtitle'),
  builder: (_) => BlocProvider(
    create: (_) => RecordExportCubit(
      context.read<MedicalFileUseCase>(),
      context.read<ExportRecord>(),
      circleId,
    )..load(),
    child: const RecordExportSheetBody(),
  ),
);
