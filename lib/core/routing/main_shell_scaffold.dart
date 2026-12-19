import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../localization/l10n_extension.dart';
import '../theme/app_colors.dart';

/// 5-tab Figma bottom navigation bar with glowing indigo dot under active icon.
class MainShellScaffold extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainShellScaffold({super.key, required this.navigationShell});

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final selectedIndex = navigationShell.currentIndex;

    final items = [
      (
        icon: Icons.grid_view_outlined,
        activeIcon: Icons.grid_view_rounded,
        tooltip: l10n.accounts,
      ),
      (
        icon: Icons.show_chart_rounded,
        activeIcon: Icons.show_chart_rounded,
        tooltip: l10n.analytics,
      ),
      (
        icon: Icons.center_focus_weak_rounded,
        activeIcon: Icons.center_focus_weak_rounded,
        tooltip: l10n.budgets,
      ),
      (
        icon: Icons.receipt_long_outlined,
        activeIcon: Icons.receipt_long_rounded,
        tooltip: l10n.transactions,
      ),
      (
        icon: Icons.tune_rounded,
        activeIcon: Icons.tune_rounded,
        tooltip: l10n.settings,
      ),
    ];

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.adaptiveSurface(context),
          border: Border(
            top: BorderSide(color: AppColors.adaptiveBorder(context), width: 1),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: List.generate(items.length, (index) {
                final item = items[index];
                final isSelected = index == selectedIndex;
                return Expanded(
                  child: Semantics(
                    label: item.tooltip,
                    selected: isSelected,
                    button: true,
                    child: InkWell(
                      onTap: () => _onDestinationSelected(index),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isSelected ? item.activeIcon : item.icon,
                            size: 22,
                            color: isSelected
                                ? AppColors.adaptiveTextPrimary(context)
                                : AppColors.adaptiveTextMuted(context),
                          ),
                          const SizedBox(height: 5),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: isSelected ? 5 : 0,
                            height: isSelected ? 5 : 0,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: AppColors.primary.withAlpha(180),
                                        blurRadius: 6,
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
