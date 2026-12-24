import 'package:material_ui/material_ui.dart';

import '../../widgets/page.dart';
import '../../widgets/tabs.dart';

/// The pages of the settings, with links to each other at the side, or on top of a narrow window.
class SettingsPage extends StatelessWidget {
  final String path;
  final Widget child;

  const SettingsPage({super.key, required this.path, required this.child});

  static const _tabs = [
    (label: 'School profile', path: '/director/settings'),
    (label: 'Academic year', path: '/director/settings/academic-year'),
    (label: 'Grading scale', path: '/director/settings/grading'),
    (label: 'Notifications', path: '/director/settings/notifications'),
    (label: 'Security', path: '/director/settings/security'),
  ];

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    return AppPage(
      title: 'Settings',
      subtitle: 'School-wide preferences',
      tabs: wide ? null : AppTabs(tabs: _tabs, current: path),
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 28,
              children: [
                SizedBox(width: 190, child: AppTabs(tabs: _tabs, current: path, vertical: true)),
                Expanded(child: child),
              ],
            )
          : child,
    );
  }
}
