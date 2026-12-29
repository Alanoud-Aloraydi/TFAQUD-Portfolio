import 'package:app/features/measurements/domain/entities/measurement_version.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/features/measurements/domain/entities/measurement_kind.dart';
import 'package:app/features/measurements/domain/entities/normal_range.dart';
import 'package:flutter/material.dart';

typedef MeasurementVerdict = ({MeasurementKind kind, MeasurementLevel level});

IconData measurementIcon(MeasurementKind kind) =>
    kind == MeasurementKind.bp ? CareIcons.heart : CareIcons.drop;
