import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import 'dev_flow_switcher.dart';

class StudentMainShell extends StatelessWidget {
  const StudentMainShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final isRootTab = location == '/student/classes' ||
        location == '/student/calendar' ||
        location == '/student/inbox' ||
        location == '/student/account';

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          navigationShell,
          if (isRootTab)
            Positioned(
              left: 20,
              right: 20,
              bottom: 24,
              child: _StudentPillNavBar(
                selectedIndex: navigationShell.currentIndex,
                onTap: (index) {
                  navigationShell.goBranch(
                    index,
                    initialLocation: index == navigationShell.currentIndex,
                  );
                },
              ),
            ),
          const Positioned(
            top: 48,
            right: 16,
            child: DevFlowSwitcherButton(),
          ),
        ],
      ),
    );
  }
}

class _StudentPillNavBar extends StatelessWidget {
  const _StudentPillNavBar({
    required this.selectedIndex,
    required this.onTap,
  });

  final int selectedIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    const items = <({String label, IconData icon})>[
      (label: 'Classes', icon: Icons.school_outlined),
      (label: 'Calendar', icon: Icons.calendar_today_outlined),
      (label: 'Inbox', icon: Icons.chat_bubble_outline),
      (label: 'Account', icon: Icons.person_outline),
    ];

    return Container(
      height: 64,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: List<Widget>.generate(items.length, (index) {
          final item = items[index];
          final selected = index == selectedIndex;
          final foreground =
              selected ? Colors.white : AppColors.onSurfaceVariant;

          return Expanded(
            child: Material(
              color: selected ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                onTap: () => onTap(index),
                borderRadius: BorderRadius.circular(999),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item.icon, size: 20, color: foreground),
                    const SizedBox(height: 2),
                    Text(
                      item.label,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
