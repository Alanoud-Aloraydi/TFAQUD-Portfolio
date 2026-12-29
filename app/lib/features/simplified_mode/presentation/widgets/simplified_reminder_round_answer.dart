import 'package:app/core/localization/spoken_arabic.dart';
import 'package:app/core/theme/app_tokens.dart';
import 'package:app/features/simplified_mode/presentation/widgets/simplified_style.dart';
import 'package:flutter/material.dart';

class SimplifiedReminderRoundAnswer extends StatelessWidget {
  const SimplifiedReminderRoundAnswer({
    super.key,
    required this.label,
    required this.icon,
    required this.fill,
    required this.ink,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color fill;
  final Color ink;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: spoken(label),
        excludeSemantics: true,
        child: SizedBox(
          width: 130,
          child: Column(
            children: <Widget>[
              SizedBox(
                width: SimplifiedStyle.answer,
                height: SimplifiedStyle.answer,
                child: FilledButton(
                  onPressed: onTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: fill,
                    foregroundColor: ink,
                    shape: const CircleBorder(),
                    padding: EdgeInsets.zero,
                  ),
                  child: Icon(icon, size: 46),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                textAlign: TextAlign.center,
                style: SimplifiedStyle.head(
                  21,
                  color: SimplifiedColors.surface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SimplifiedReminderIconHero extends StatelessWidget {
  const SimplifiedReminderIconHero({
    super.key,
    required this.icon,
    required this.ground,
    required this.height,
  });

  final IconData icon;
  final Color ground;
  final double height;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: ground,
    child: Center(
      child: Icon(
        icon,
        size: height * .45,
        color: AppSettingsTileColors.onTile,
      ),
    ),
  );
}
