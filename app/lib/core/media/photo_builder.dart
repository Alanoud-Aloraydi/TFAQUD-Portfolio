import 'dart:typed_data';

import 'package:app/core/media/photo_cubit.dart';
import 'package:app/core/media/photo_ref.dart';
import 'package:app/core/media/photo_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Builds with the bytes of a photo or null while there are none
class PhotoBuilder extends StatelessWidget {
  const PhotoBuilder({super.key, required this.photo, required this.builder});

  final PhotoRef photo;
  final Widget Function(BuildContext context, Uint8List? bytes) builder;

  @override
  Widget build(BuildContext context) => BlocProvider<PhotoCubit>(
    key: ValueKey<PhotoRef>(photo),
    create: (context) => PhotoCubit(context.read<PhotoRepository>(), photo),
    child: BlocBuilder<PhotoCubit, Uint8List?>(builder: builder),
  );
}
