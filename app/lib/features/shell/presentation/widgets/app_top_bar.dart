import 'package:app/core/media/photo_ref.dart';
import 'package:app/core/navigation/routes.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/media/person_photo.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/theme/materials/glass_style.dart';
import 'package:app/core/widgets/navigation/glass_icon_button.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({
    super.key,
    this.displayName,
    this.avatarCode,
    this.onAccountClosed,
    this.circles,
    this.needsReply = 0,
    this.onNotifications,
  });

  final String? displayName;
  final String? avatarCode;
  final VoidCallback? onAccountClosed;

  final Widget? circles;

  final int needsReply;

  final VoidCallback? onNotifications;

  @override
  Size get preferredSize =>
      const Size.fromHeight(kToolbarHeight + AppSpacing.sm);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: AppSemanticColors.transparent,
      flexibleSpace: const IgnorePointer(child: TopBarScrollEdge()),
      toolbarHeight: kToolbarHeight + AppSpacing.sm,
      leadingWidth: AppSizes.avatarPortrait + AppSpacing.lg,
      leading: Padding(
        padding: const EdgeInsetsDirectional.only(start: AppSpacing.lg),
        child: Center(
          child: TopBarAccountButton(
            displayName: displayName,
            avatarCode: avatarCode,
            onAccountClosed: onAccountClosed,
          ),
        ),
      ),
      centerTitle: true,
      titleSpacing: AppSpacing.sm,
      title: circles,
      actions: <Widget>[
        TopBarNotificationsButton(
          needsReply: needsReply,
          onPressed: onNotifications,
        ),
        const SizedBox(width: AppSpacing.lg),
      ],
    );
  }
}

class TopBarScrollEdge extends StatelessWidget {
  const TopBarScrollEdge({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(gradient: AppGlass.scrollEdge),
    );
  }
}

class TopBarAccountButton extends StatelessWidget {
  const TopBarAccountButton({
    super.key,
    this.displayName,
    this.avatarCode,
    this.onAccountClosed,
  });

  final String? displayName;
  final String? avatarCode;
  final VoidCallback? onAccountClosed;

  @override
  Widget build(BuildContext context) {
    return GlassIconButton(
      size: AppSizes.avatarPortrait,
      tooltip: context.tr('topbar.account'),
      icon: displayName == null
          ? const Icon(PeopleIcons.user)
          : PersonPhoto(
              name: displayName!,
              photo: const AccountPhoto(),
              avatarCode: avatarCode,
              size: AppSizes.avatarPortrait,
            ),
      onPressed: () async {
        await context.push<void>(Routes.account);
        if (context.mounted) onAccountClosed?.call();
      },
    );
  }
}

class TopBarNotificationsButton extends StatelessWidget {
  const TopBarNotificationsButton({
    super.key,
    required this.needsReply,
    this.onPressed,
  });

  final int needsReply;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return GlassIconButton(
      // The tooltip is what a screen reader says so it carries the count
      tooltip: needsReply > 0
          ? context.tr(
              'topbar.notifications_new',
              args: <String>['$needsReply'],
            )
          : context.tr('topbar.notifications'),
      // The badge never uses the error red for contrast
      icon: needsReply > 0
          ? Badge(
              label: Text('$needsReply'),
              backgroundColor: AppSemanticColors.textPrimary,
              textColor: AppSemanticColors.surfaceContent,
              child: const Icon(NoticeIcons.bell),
            )
          : const Icon(NoticeIcons.bell),
      onPressed: onPressed,
    );
  }
}
