import 'package:app/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

class CareIconTile extends StatelessWidget {
  const CareIconTile({
    super.key,
    required this.icon,
    required this.background,
    this.size = 44,
  });

  final IconData icon;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(size / 4),
        ),
        child: Icon(icon, size: size / 2, color: AppSettingsTileColors.onTile),
      ),
    );
  }
}
