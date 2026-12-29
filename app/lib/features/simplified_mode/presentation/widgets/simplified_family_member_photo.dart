import 'package:app/core/constants/icons/action_icons.dart';
import 'package:app/core/media/photo_ref.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/media/person_photo.dart';
import 'package:app/features/appointments/domain/entities/appointment.dart';
import 'package:app/features/circles/domain/entities/circle_member.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_style.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class SimplifiedFamilyMemberPhoto extends StatelessWidget {
  const SimplifiedFamilyMemberPhoto({
    super.key,
    required this.member,
    required this.circleId,
  });

  final CircleMember member;
  final String circleId;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        PersonPhoto(
          name: member.name,
          photo: MemberPhoto(circleId, member.accountId ?? ''),
          avatarCode: member.avatarCode,
          size: 72,
        ),
        PositionedDirectional(
          bottom: -2,
          end: 0,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: SimplifiedColors.success,
              shape: BoxShape.circle,
              border: Border.all(color: SimplifiedColors.surface, width: 3),
            ),
            child: const Icon(
              PeopleIcons.phoneCall,
              size: 14,
              color: SimplifiedColors.surface,
            ),
          ),
        ),
      ],
    );
  }
}

class SimplifiedCompanions extends StatelessWidget {
  const SimplifiedCompanions({
    super.key,
    required this.circleId,
    required this.companions,
    this.onDark = false,
  });

  final String circleId;
  final List<AppointmentCompanion> companions;

  final bool onDark;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    alignment: onDark ? WrapAlignment.center : WrapAlignment.start,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: <Widget>[
      Text(
        context.tr('simplified_mode.with_you'),
        style: SimplifiedStyle.label(
          SimplifiedStyle.caption,
          color: onDark ? SimplifiedColors.surface : SimplifiedColors.muted,
        ),
      ),
      for (final AppointmentCompanion one in companions)
        SimplifiedPersonChip(
          circleId: circleId,
          accountId: one.id,
          name: one.name,
          avatarCode: one.avatarCode,
          onDark: onDark,
        ),
    ],
  );
}

class SimplifiedPersonChip extends StatelessWidget {
  const SimplifiedPersonChip({
    super.key,
    required this.circleId,
    required this.accountId,
    required this.name,
    this.avatarCode,
    this.onDark = false,
  });

  final String circleId;
  final String? accountId;
  final String name;
  final String? avatarCode;

  final bool onDark;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsetsDirectional.fromSTEB(6, 6, 16, 6),
    decoration: BoxDecoration(
      color: onDark
          ? SimplifiedColors.surface.withValues(alpha: .14)
          : SimplifiedColors.chip,
      borderRadius: BorderRadius.circular(26),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ExcludeSemantics(
          child: PersonPhoto(
            name: name,
            photo: PhotoRef.person(circleId, accountId),
            avatarCode: avatarCode,
            size: 32,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            name,
            style: SimplifiedStyle.label(
              SimplifiedStyle.caption,
              color: onDark ? SimplifiedColors.surface : SimplifiedColors.ink,
            ),
          ),
        ),
      ],
    ),
  );
}
