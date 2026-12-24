import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import 'tap.dart';

/// Links between the pages of one record or section. The current one is bold with a bar next to it.
class AppTabs extends StatelessWidget {
  final List<({String label, String path})> tabs;
  final String current;

  /// Below each other, as a menu at the side of a page.
  final bool vertical;

  const AppTabs({super.key, required this.tabs, required this.current, this.vertical = false});

  @override
  Widget build(BuildContext context) {
    final items = [for (final tab in tabs) _tab(context, tab.label, tab.path)];
    if (vertical) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 4, children: items);
    return DecoratedBox(
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
      child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: items)),
    );
  }

  Widget _tab(BuildContext context, String label, String path) {
    final selected = path == current;
    const bar = BorderSide(color: AppColors.primary, width: 3);
    const none = BorderSide(color: Colors.transparent, width: 3);
    return Semantics(
      link: true,
      selected: selected,
      child: AppTap(
        onTap: () => context.go(path),
        radius: 4,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            border: vertical
                ? Border(left: selected ? bar : none)
                : Border(bottom: selected ? bar : none),
          ),
          child: Text(
            label,
            style: AppText.body.copyWith(
              color: selected ? AppColors.primary : AppColors.text,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}
