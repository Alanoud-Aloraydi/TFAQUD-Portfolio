import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/widgets/pickers/ruler_wheel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class RulerPicker extends StatefulWidget {
  const RulerPicker({
    super.key,
    required this.min,
    required this.max,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    required this.valueLabel,
    this.step = 1,
    this.isMajor,
    this.tickLabel,
    this.look = const RulerLook(),
  }) : assert(min < max && value >= min && value <= max && step > 0);

  final int min;
  final int max;
  final int value;
  final ValueChanged<int> onChanged;

  final String semanticLabel;

  final String Function(int value) valueLabel;

  final int step;

  final bool Function(int value)? isMajor;

  final String Function(int value)? tickLabel;

  final RulerLook look;

  @override
  State<RulerPicker> createState() => RulerPickerState();
}

class RulerLook {
  const RulerLook({
    this.scale = 1,
    this.mark = AppSemanticColors.pickerMark,
    this.major = AppSemanticColors.textPrimary,
    this.minor = AppSemanticColors.borderControlBase,
    this.label = AppSemanticColors.textSupporting,
  });

  final double scale;

  final Color mark;

  final Color major;
  final Color minor;

  final Color label;
}

class RulerPickerState extends State<RulerPicker> {
  static const double _height = 64;

  late final FixedExtentScrollController _controller =
      FixedExtentScrollController(initialItem: indexOf(widget.value));

  int indexOf(int value) => (value - widget.min) ~/ widget.step;

  @override
  void didUpdateWidget(RulerPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    final int index = indexOf(widget.value);
    if (_controller.hasClients && _controller.selectedItem != index) {
      _controller.jumpToItem(index);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _select(int index) {
    final int value = widget.min + index * widget.step;
    if (value == widget.value) return;
    HapticFeedback.selectionClick();
    widget.onChanged(value);
  }

  void _jump(int value) =>
      _controller.jumpToItem(indexOf(value.clamp(widget.min, widget.max)));

  @override
  Widget build(BuildContext context) {
    return RulerSliderSemantics(
      picker: widget,
      onJump: _jump,
      child: SizedBox(
        height: _height * widget.look.scale,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            RulerWheel(
              controller: _controller,
              picker: widget,
              lastIndex: indexOf(widget.max),
              onSelected: _select,
            ),
            RulerMark(look: widget.look),
          ],
        ),
      ),
    );
  }
}

class RulerMark extends StatelessWidget {
  const RulerMark({super.key, this.look = const RulerLook()});

  final RulerLook look;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: Alignment.topCenter,
        child: Container(
          width: 3 * look.scale,
          height: 34 * look.scale,
          decoration: BoxDecoration(
            color: look.mark,
            borderRadius: BorderRadius.circular(AppRadius.capsule),
          ),
        ),
      ),
    );
  }
}
