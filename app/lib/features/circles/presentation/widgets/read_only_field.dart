import 'package:app/core/widgets/layout/inset_field_row.dart';
import 'package:app/core/widgets/layout/inset_group.dart';
import 'package:flutter/material.dart';

class ReadOnlyField extends StatelessWidget {
  const ReadOnlyField({
    super.key,
    required this.label,
    required this.note,
    required this.child,
  });

  final String label;
  final String note;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return InsetGroup(
      children: <Widget>[
        InsetFieldRow(
          label: label,
          trailing: Text(note, style: text.bodySmall),
          child: DefaultTextStyle.merge(style: text.bodyLarge, child: child),
        ),
      ],
    );
  }
}
