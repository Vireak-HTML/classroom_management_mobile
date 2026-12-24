import 'package:flutter/semantics.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/access.dart';
import '../core/api/api_service.dart';
import '../core/theme.dart';
import '../widgets/logo.dart';
import '../widgets/tap.dart';

const _pages = [
  (label: 'Dashboard', icon: Icons.grid_view_rounded, path: '/director/dashboard'),
  (label: 'Branches', icon: Icons.apartment_rounded, path: '/director/branches'),
  (label: 'Approvals', icon: Icons.check_circle_outline_rounded, path: '/director/approvals'),
  (label: 'Staff', icon: Icons.people_outline_rounded, path: '/director/staff'),
  (label: 'Students', icon: Icons.school_outlined, path: '/director/students'),
  (label: 'Academics', icon: Icons.menu_book_outlined, path: '/director/academics'),
  (label: 'Finance', icon: Icons.attach_money_rounded, path: '/director/finance'),
  (label: 'Reports', icon: Icons.bar_chart_rounded, path: '/director/reports'),
  (label: 'Announcements', icon: Icons.chat_bubble_outline_rounded, path: '/director/announcements'),
  (label: 'Roles & Permissions', icon: Icons.shield_outlined, path: '/director/roles-permissions'),
  (label: 'Settings', icon: Icons.settings_outlined, path: '/director/settings'),
];

/// The main menu. With [open] false it only shows icons, with the names as tooltips.
class AppMenu extends StatelessWidget {
  /// The address of the current page.
  final String path;
  final bool open;

  /// Runs before a page opens, for example to close the menu on a phone.
  final VoidCallback? onLeave;

  const AppMenu({super.key, required this.path, this.open = true, this.onLeave});

  @override
  Widget build(BuildContext context) {
    final api = ApiService.instance;
    return Semantics(
      role: SemanticsRole.navigation,
      label: 'Main menu',
      container: true,
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: AppLayout.topBar,
            child: Padding(
              padding: const EdgeInsets.only(left: 18),
              child: Align(alignment: Alignment.centerLeft, child: Logo(withName: open)),
            ),
          ),
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: api.pendingApprovalsCount,
              builder: (context, pending, _) => ListView(
                primary: false,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                children: [
                  for (final page in _pages)
                    if (api.canOpen(page.path))
                      _item(context, page, badge: page.label == 'Approvals' && pending > 0 ? pending : null),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _item(BuildContext context, ({String label, IconData icon, String path}) page, {int? badge}) {
    final selected = path == page.path || path.startsWith('${page.path}/');
    final color = selected ? AppColors.primary : AppColors.text;
    final icon = Icon(page.icon, size: 20, color: selected ? AppColors.primary : AppColors.muted);
    final item = Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Semantics(
        link: true,
        selected: selected,
        container: true,
        label: badge == null ? page.label : '${page.label}, $badge waiting',
        child: Material(
          color: selected ? AppColors.primarySoft : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: AppTap(
            onTap: () {
              onLeave?.call();
              context.go(page.path);
            },
            child: ExcludeSemantics(
              child: Container(
                height: 44,
                padding: const EdgeInsets.only(left: 14, right: 10),
                child: Row(
                  children: [
                    Badge(isLabelVisible: !open && badge != null, backgroundColor: AppColors.danger, child: icon),
                    if (open) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          page.label,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body.copyWith(
                            color: color,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ),
                      if (badge != null)
                        Badge(
                          label: Text('$badge'),
                          backgroundColor: AppColors.danger,
                          textStyle: AppText.label.copyWith(fontSize: 12),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          largeSize: 20,
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return open ? item : Tooltip(message: page.label, excludeFromSemantics: true, child: item);
  }
}
