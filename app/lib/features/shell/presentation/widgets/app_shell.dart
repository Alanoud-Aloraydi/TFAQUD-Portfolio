import 'package:app/core/constants/icons/action_icons.dart';
import 'package:app/core/theme/materials/native_glass.dart';
import 'package:app/core/constants/app_icons.dart';
import 'package:app/core/localization/spoken_arabic.dart';
import 'package:app/core/theme/app_semantic_colors.dart';
import 'package:app/core/theme/foundations/app_sizes.dart';
import 'package:app/core/theme/materials/glass_style.dart';
import 'package:app/core/widgets/navigation/glass.dart';
import 'package:app/features/shell/presentation/widgets/frosted_tab_bar.dart';
import 'package:app/features/shell/presentation/widgets/shell_tabs.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:native_glass_navbar/native_glass_navbar.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
    required this.topBar,
    required this.onAdd,
    this.body,
  });

  final StatefulNavigationShell navigationShell;
  final PreferredSizeWidget topBar;
  final VoidCallback? onAdd;
  final Widget? body;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: topBar,
      body: body ?? navigationShell,
      // On iOS 26 the native tab bar draws the add button beside itself
      floatingActionButton: NativeGlass.isSupported
          ? null
          : GlassAddButton(tooltip: context.tr('tab.add'), onPressed: onAdd),
      bottomNavigationBar: AppBottomBar(
        onAdd: onAdd,
        currentIndex: navigationShell.currentIndex,
        onTab: (int index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
      ),
    );
  }
}

class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTab,
    this.onAdd,
  });

  final int currentIndex;
  final ValueChanged<int> onTab;

  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? add = onAdd;
    final Widget frosted = FrostedTabBar(
      currentIndex: currentIndex,
      onTab: onTab,
    );
    // The native view cannot exist on the web so it is never built there
    if (kIsWeb) return frosted;

    return NativeGlassNavBar(
      currentIndex: currentIndex,
      onTap: onTab,
      tintColor: AppSemanticColors.navigationSelected,
      actionButton: add == null
          ? null
          : TabBarActionButton(symbol: 'plus', onTap: add),
      tabs: <NativeGlassNavBarItem>[
        for (final ShellTab tab in shellTabs)
          NativeGlassNavBarItem(
            label: context.tr(tab.labelKey),
            symbol: tab.symbol,
            selectedSymbol: tab.selectedSymbol,
          ),
      ],
      fallback: frosted,
    );
  }
}

class GlassAddButton extends StatelessWidget {
  const GlassAddButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
  });

  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;

    return Tooltip(
      message: tooltip,
      child: SizedBox.square(
        dimension: AppGlass.addButtonSize,
        child: GlassSurface(
          borderRadius: BorderRadius.circular(AppGlass.addButtonSize / 2),
          child: Material(
            type: MaterialType.transparency,
            child: Semantics(
              button: true,
              enabled: enabled,
              label: spoken(tooltip),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onPressed,
                child: Center(
                  child: Icon(
                    ActionIcons.plus,
                    size: AppSizes.iconAction,
                    color: enabled
                        ? AppSemanticColors.textPrimary
                        : AppGlass.disabledIcon,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
