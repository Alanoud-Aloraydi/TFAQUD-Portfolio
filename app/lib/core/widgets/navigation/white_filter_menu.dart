import 'package:app/core/widgets/navigation/glass_filter_button.dart';
import 'package:app/core/widgets/overlays/glass_menu_item.dart';
import 'package:flutter/widgets.dart';

class WhiteFilterMenu<T extends Object> extends StatefulWidget {
  const WhiteFilterMenu({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  State<WhiteFilterMenu<T>> createState() => _WhiteFilterMenuState<T>();
}

class _WhiteFilterMenuState<T extends Object>
    extends State<WhiteFilterMenu<T>> {
  bool _menuOpen = false;

  String get _label =>
      widget.options[widget.selected] ?? widget.options.values.first;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Builder(
      builder: (anchorContext) => Opacity(
        opacity: _menuOpen ? 0 : 1,
        child: GlassFilterButton(
          label: _label,
          active: widget.selected != widget.options.keys.first,
          onPressed: () => _openGlass(anchorContext),
        ),
      ),
    ),
  );

  Future<void> _openGlass(BuildContext anchorContext) async {
    setState(() => _menuOpen = true);
    final value = await showGlassMenu<T>(
      anchorContext: anchorContext,
      semanticLabel: _label,
      anchorContent: GlassFilterButton.mark,
      sections: [
        [
          for (final option in widget.options.entries)
            GlassMenuItem<T>(
              value: option.key,
              label: option.value,
              selected: option.key == widget.selected,
            ),
        ],
      ],
    );
    if (!mounted) return;
    setState(() => _menuOpen = false);
    if (value != null) widget.onChanged(value);
  }
}
