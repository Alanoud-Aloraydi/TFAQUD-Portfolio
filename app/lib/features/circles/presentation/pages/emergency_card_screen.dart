import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app/core/navigation/routes.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/widgets/buttons/back_link.dart';
import 'package:app/core/widgets/feedback/app_toast.dart';
import 'package:app/core/widgets/layout/content_switcher.dart';
import 'package:app/features/circles/domain/entities/card_picture.dart';
import 'package:app/features/circles/presentation/cubit/emergency_card_cubit.dart';
import 'package:app/features/circles/presentation/widgets/emergency_card_content.dart';
import 'package:app/features/circles/presentation/widgets/page_frame_padding.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class EmergencyCardScreen extends StatefulWidget {
  const EmergencyCardScreen({super.key, this.closeTo = Routes.circle});

  final String closeTo;

  @override
  State<EmergencyCardScreen> createState() => _EmergencyCardScreenState();
}

class _EmergencyCardScreenState extends State<EmergencyCardScreen> {
  final GlobalKey cardKey = GlobalKey();

  Future<void> export() async {
    final EmergencyCardCubit cubit = context.read<EmergencyCardCubit>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String failed = context.tr('record_export.failed');
    final bool shared = await cubit.share(
      pictureOfCard(cardKey),
      context.tr('circles.card_title'),
    );
    if (!shared) AppToast.showText(messenger, failed, kind: ToastKind.error);
  }

  bool _english = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<EmergencyCardCubit, EmergencyCardState>(
          listenWhen: (EmergencyCardState before, EmergencyCardState after) =>
              after.sessionEnded && !before.sessionEnded,
          listener: (BuildContext context, EmergencyCardState state) =>
              context.go(Routes.auth),
          builder: (BuildContext context, EmergencyCardState state) =>
              EmergencyCardPage(
                state: state,
                closeTo: widget.closeTo,
                cardKey: cardKey,
                english: _english,
                onLanguage: (bool english) =>
                    setState(() => _english = english),
                onExport: state.sharing ? null : export,
              ),
        ),
      ),
    );
  }
}

class EmergencyCardPage extends StatelessWidget {
  const EmergencyCardPage({
    super.key,
    required this.state,
    required this.closeTo,
    required this.cardKey,
    required this.english,
    required this.onLanguage,
    required this.onExport,
  });

  final EmergencyCardState state;
  final String closeTo;
  final GlobalKey cardKey;
  final bool english;
  final ValueChanged<bool> onLanguage;

  final VoidCallback? onExport;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: pageFramePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          EmergencyCardTopRow(
            closeTo: closeTo,
            canExport: state.status == EmergencyCardStatus.ready,
            onExport: onExport,
          ),
          const SizedBox(height: AppSpacing.md),
          Semantics(
            header: true,
            child: Text(
              context.tr('circles.card_title'),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Expanded(
            child: ContentSwitcher(
              stateKey: state.status,
              child: EmergencyCardContent(
                state: state,
                cardKey: cardKey,
                english: english,
                onLanguage: onLanguage,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Null when the card is not on the screen
Future<CardPicture?> pictureOfCard(GlobalKey boundary) async {
  final RenderObject? object = boundary.currentContext?.findRenderObject();
  if (object is! RenderRepaintBoundary) return null;
  // Three pixels per point keeps print sharp
  const double scale = 3;
  try {
    final ui.Image image = await object.toImage(pixelRatio: scale);
    final ByteData? png = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    if (png == null) return null;
    return (
      png: png.buffer.asUint8List(),
      width: image.width / scale,
      height: image.height / scale,
    );
  } on Exception {
    return null;
  }
}

class EmergencyCardTopRow extends StatelessWidget {
  const EmergencyCardTopRow({
    super.key,
    required this.closeTo,
    required this.canExport,
    required this.onExport,
  });

  final String closeTo;
  final bool canExport;
  final VoidCallback? onExport;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        BackLink(
          onPressed: context.canPop()
              ? () => context.pop()
              : () => context.go(closeTo),
        ),
        const Spacer(),
        if (canExport)
          TextButton.icon(
            onPressed: onExport,
            icon: const Icon(NoticeIcons.export, size: AppSizes.iconSmall),
            label: Text(context.tr('emergency_card.export')),
          ),
      ],
    );
  }
}
