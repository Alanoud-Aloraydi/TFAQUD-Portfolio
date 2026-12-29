import 'package:easy_localization/easy_localization.dart';
import 'package:app/core/widgets/navigation/glass_segmented_control.dart';
import 'package:flutter/material.dart';

enum HomeCategory { medications, measurements, appointments }

mixin HomeCategorySelection<T extends StatefulWidget> on State<T> {
  HomeCategory category = HomeCategory.medications;

  void selectCategory(HomeCategory value) {
    if (value != category) setState(() => category = value);
  }
}

class HomeCategoryControl extends StatelessWidget {
  const HomeCategoryControl({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.counts,
    this.showCounts = true,
  });

  final HomeCategory selected;
  final ValueChanged<HomeCategory> onChanged;

  final Map<HomeCategory, int> counts;
  final bool showCounts;

  @override
  Widget build(BuildContext context) => GlassSegmentedControl<HomeCategory>(
    segments: <HomeCategory, String>{
      for (final HomeCategory value in HomeCategory.values)
        value: context.tr('home_category.${value.name}'),
    },
    selected: selected,
    onChanged: onChanged,
    counts: showCounts ? counts : null,
  );
}
