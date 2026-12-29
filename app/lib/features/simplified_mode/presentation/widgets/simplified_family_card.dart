import 'package:app/core/utils/phone_call.dart';

import 'dart:async';

import 'package:app/core/localization/spoken_arabic.dart';
import 'package:app/features/circles/domain/entities/circle_member.dart';
import 'package:app/features/circles/domain/entities/circle_overview.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_family_member_photo.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_style.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_weather.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class SimplifiedFamilyCard extends StatelessWidget {
  const SimplifiedFamilyCard({
    super.key,
    required this.family,
    required this.circleId,
  });

  final List<CircleMember> family;
  final String circleId;

  static List<String> lines(BuildContext context, List<CircleMember> family) =>
      <String>[
        _title(context, family),
        for (final CircleMember member in family) member.name,
      ];

  static String _title(BuildContext context, List<CircleMember> family) =>
      context.tr(
        family.length > 3
            ? 'simplified_mode.family_title_swipe'
            : 'simplified_mode.family_title',
      );

  @override
  Widget build(BuildContext context) {
    return SimplifiedCard(
      padding: const EdgeInsets.all(SimplifiedStyle.gap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            _title(context, family),
            style: SimplifiedStyle.head(SimplifiedStyle.body),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (final CircleMember member in family)
                  SimplifiedFamilyMember(member: member, circleId: circleId),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SimplifiedFamilyMember extends StatelessWidget {
  const SimplifiedFamilyMember({
    super.key,
    required this.member,
    required this.circleId,
  });

  final CircleMember member;
  final String circleId;

  Future<void> _call() async {
    final String? phone = member.phoneNumber;
    if (phone == null) return;
    await callNumber(phone);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: spoken(
        context.tr('simplified_mode.call_member', args: <String>[member.name]),
      ),
      onTap: _call,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(SimplifiedStyle.radius),
        onTap: _call,
        child: SizedBox(
          width: 88,
          child: Column(
            children: <Widget>[
              SimplifiedFamilyMemberPhoto(member: member, circleId: circleId),
              const SizedBox(height: 6),
              Text(
                member.name.split(' ').first,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SimplifiedStyle.head(SimplifiedStyle.caption),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
