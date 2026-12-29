import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/constants/cities/cities.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/app_text_theme.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/core/theme/foundations/app_spacing.dart';
import 'package:app/core/utils/text_limits.dart';
import 'package:app/core/widgets/buttons/pill_button.dart';
import 'package:app/core/widgets/overlays/glass_menu_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<String?> showCitySheet(
  BuildContext context, {
  String? selected,
  String titleKey = 'circles.city_sheet_title',
}) {
  return showGlassSheet<String>(
    context,
    title: context.tr(titleKey),
    builder: (BuildContext context) => CitySheet(selected: selected),
  );
}

class CitySheet extends StatefulWidget {
  const CitySheet({super.key, this.selected});

  final String? selected;

  @override
  State<CitySheet> createState() => _CitySheetState();
}

class _CitySheetState extends State<CitySheet> {
  late final City? _saved = Cities.find(widget.selected);
  late String? _selected = _saved?.name ?? widget.selected;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final String typed = _query.trim().replaceAll(RegExp(r'\s+'), ' ');
    final City? saved = typed.isEmpty ? _saved : null;
    final List<City> cities = <City>[
      ?saved,
      for (final City city in Cities.search(typed))
        if (city != saved) city,
    ];
    final double listHeight = MediaQuery.sizeOf(context).height * 0.4;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        CitySearchField(
          onChanged: (String value) => setState(() => _query = value),
        ),
        const SizedBox(height: AppSpacing.sm),
        CityList(
          typed: typed.isEmpty || Cities.find(typed) != null ? null : typed,
          cities: cities,
          selected: _selected,
          height: listHeight,
          onSelected: (String city) => setState(() => _selected = city),
        ),
        const SizedBox(height: AppSpacing.md),
        PillButton(
          label: context.tr('circles.city_confirm'),
          onPressed: _selected == null
              ? null
              : () => Navigator.of(context).pop(_selected),
        ),
      ],
    );
  }
}

const int cityMaxLength = 60;

class CitySearchField extends StatelessWidget {
  const CitySearchField({super.key, required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      inputFormatters: const <TextInputFormatter>[
        CodePointLengthFormatter(cityMaxLength),
      ],
      decoration: InputDecoration(
        hintText: context.tr('circles.city_search'),
        prefixIcon: const Icon(ActionIcons.search),
      ),
    );
  }
}

class CityList extends StatelessWidget {
  const CityList({
    super.key,
    required this.typed,
    required this.cities,
    required this.selected,
    required this.height,
    required this.onSelected,
  });

  final String? typed;
  final List<City> cities;
  final String? selected;
  final double height;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final String unlisted = context.tr('circles.city_unlisted');
    final List<(String, String)> rows = <(String, String)>[
      for (final City city in cities) (city.name, city.country),
      if (typed case final String name) (name, unlisted),
    ];
    return SizedBox(
      height: height,
      child: ListView.separated(
        itemCount: rows.length,
        separatorBuilder: (BuildContext context, int index) => const Divider(),
        itemBuilder: (BuildContext context, int index) {
          final (String name, String note) = rows[index];
          return CityTile(
            city: name,
            note: note,
            chosen: name == selected,
            onTap: () => onSelected(name),
          );
        },
      ),
    );
  }
}

class CityTile extends StatelessWidget {
  const CityTile({
    super.key,
    required this.city,
    required this.note,
    required this.chosen,
    required this.onTap,
  });

  final String city;
  final String note;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return ListTile(
      leading: Icon(
        ScheduleIcons.mapPin,
        color: chosen
            ? AppSemanticColors.textPrimary
            : context.tokens.textSecondary,
      ),
      title: Text(
        city,
        style: text.bodyLarge?.copyWith(
          fontWeight: chosen ? AppTextTheme.bold : AppTextTheme.regular,
        ),
      ),
      subtitle: Text(
        note,
        style: text.bodySmall?.copyWith(color: context.tokens.textSecondary),
      ),
      trailing: chosen
          ? const Icon(ActionIcons.check, color: AppSemanticColors.textPrimary)
          : null,
      onTap: onTap,
    );
  }
}
