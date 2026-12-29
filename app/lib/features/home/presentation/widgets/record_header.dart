import 'package:app/features/home/presentation/widgets/home_category_control.dart';
import 'package:app/features/home/presentation/widgets/record_export_sheet.dart';
import 'package:app/core/widgets/layout/large_title.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class RecordHeader extends StatelessWidget {
  const RecordHeader({
    super.key,
    required this.circleId,
    required this.category,
    required this.onChanged,
  });

  final String circleId;
  final HomeCategory category;
  final ValueChanged<HomeCategory> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: LargeTitle(
                title: context.tr('tab.record'),
                subtitle: context.tr('record_export.tab_subtitle'),
              ),
            ),
            TextButton.icon(
              onPressed: () =>
                  showRecordExportSheet(context, circleId: circleId),
              icon: const Icon(CupertinoIcons.share),
              label: Text(context.tr('record_export.share_action')),
            ),
          ],
        ),
        HomeCategoryControl(
          counts: const {},
          showCounts: false,
          selected: category,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
