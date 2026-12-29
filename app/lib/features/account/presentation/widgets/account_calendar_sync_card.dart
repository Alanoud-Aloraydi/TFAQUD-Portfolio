import 'package:app/core/media/person_photo.dart';
import 'package:app/core/media/photo_ref.dart';
import 'package:app/core/widgets/layout/section_title.dart';
import 'package:app/core/widgets/layout/settings_icon_tile.dart';
import 'package:app/features/calendar_sync/presentation/widgets/calendar_sync_circles.dart';
import 'package:app/features/calendar_sync/presentation/widgets/calendar_sync_notice.dart';
import 'package:app/features/circles/domain/entities/my_circles.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';

class AccountCalendarSyncCard extends StatelessWidget {
  const AccountCalendarSyncCard({super.key, required this.circles});

  final List<CareCircleSummary> circles;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(context.tr('circle_overview.calendar_sync_title')),
        CalendarSyncCircleList(
          circles: <CalendarSyncCircle>[
            for (final CareCircleSummary circle in circles)
              (
                id: circle.id,
                name: circle.name,
                leading: PersonPhoto(
                  name: circle.patientName ?? circle.name,
                  photo: circle.isPatient
                      ? const AccountPhoto()
                      : PatientPhoto(circle.id),
                  avatarCode: circle.patientAvatarCode,
                  size: SettingsIconTile.size,
                ),
              ),
          ],
        ),
        CalendarSyncNotice(
          circleIds: <String>[
            for (final CareCircleSummary circle in circles) circle.id,
          ],
        ),
        const CalendarSyncHint(),
      ],
    );
  }
}
