import 'package:app/features/weather/domain/usecases/read_weather.dart';

import 'dart:async';

import 'package:app/features/weather/presentation/cubit/weather_cubit.dart';
import 'package:app/features/weather/domain/entities/patient_weather.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WeatherNow extends StatelessWidget {
  const WeatherNow({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.builder,
  });

  final double? latitude;
  final double? longitude;
  final Widget Function(BuildContext context, PatientWeather? weather) builder;

  @override
  Widget build(BuildContext context) => BlocProvider<WeatherCubit>(
    create: (_) =>
        WeatherCubit(context.read<ReadWeather>())..read(latitude, longitude),
    child: _WeatherFollow(
      latitude: latitude,
      longitude: longitude,
      builder: builder,
    ),
  );
}

class _WeatherFollow extends StatefulWidget {
  const _WeatherFollow({
    required this.latitude,
    required this.longitude,
    required this.builder,
  });

  final double? latitude;
  final double? longitude;
  final Widget Function(BuildContext context, PatientWeather? weather) builder;

  @override
  State<_WeatherFollow> createState() => _WeatherFollowState();
}

class _WeatherFollowState extends State<_WeatherFollow> {
  @override
  void didUpdateWidget(_WeatherFollow oldWidget) {
    super.didUpdateWidget(oldWidget);
    unawaited(
      context.read<WeatherCubit>().read(widget.latitude, widget.longitude),
    );
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<WeatherCubit, PatientWeather?>(builder: widget.builder);
}
