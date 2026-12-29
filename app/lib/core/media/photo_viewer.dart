import 'dart:typed_data';

import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_motion.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

void openPhotoViewer(BuildContext context, Uint8List bytes) {
  Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      transitionDuration: AppMotion.contentEnter,
      reverseTransitionDuration: AppMotion.contentExit,
      pageBuilder: (_, _, _) => PhotoViewerPage(bytes: bytes),
      transitionsBuilder: (_, Animation<double> animation, _, Widget child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

class PhotoViewerPage extends StatefulWidget {
  const PhotoViewerPage({super.key, required this.bytes});

  final Uint8List bytes;

  @override
  State<PhotoViewerPage> createState() => _PhotoViewerPageState();
}

class _PhotoViewerPageState extends State<PhotoViewerPage>
    with SingleTickerProviderStateMixin {
  final TransformationController _zoom = TransformationController();

  static const double _closeAt = 120;
  static const double _flick = 800;

  double _drag = 0;
  double _from = 0;

  late final AnimationController _back;

  @override
  void initState() {
    super.initState();
    _zoom.addListener(() => setState(() {}));
    _back = AnimationController(vsync: this, duration: AppMotion.contentExit)
      ..addListener(() => setState(() => _drag = _from * (1 - _back.value)));
  }

  double get _fade => (1 - _drag.abs() / (_closeAt * 3)).clamp(0.3, 1.0);

  void _dragBy(DragUpdateDetails details) =>
      setState(() => _drag += details.delta.dy);

  void _release(DragEndDetails details) {
    final double speed = details.primaryVelocity ?? 0;
    if (_drag.abs() > _closeAt || speed.abs() > _flick) {
      Navigator.pop(context);
      return;
    }
    _from = _drag;
    if (MediaQuery.disableAnimationsOf(context)) {
      setState(() => _drag = 0);
    } else {
      _back.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _zoom.dispose();
    _back.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool zoomed = _zoom.value.getMaxScaleOnAxis() > 1.01;
    return Scaffold(
      backgroundColor: AppSemanticColors.textPrimary.withValues(alpha: _fade),
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: GestureDetector(
              onVerticalDragUpdate: zoomed ? null : _dragBy,
              onVerticalDragEnd: zoomed ? null : _release,
              child: Transform.translate(
                offset: Offset(0, _drag),
                child: InteractiveViewer(
                  transformationController: _zoom,
                  panEnabled: zoomed,
                  maxScale: 5,
                  child: Center(
                    child: Image.memory(widget.bytes, fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: MediaQuery.paddingOf(context).top + AppSpacing.sm,
            start: AppSpacing.md,
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              tooltip: context.tr('common.close'),
              icon: const Icon(
                CupertinoIcons.xmark,
                color: AppSemanticColors.surfaceContent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
