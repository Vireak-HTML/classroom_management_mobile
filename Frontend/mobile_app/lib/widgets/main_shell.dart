import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'loads.dart';
import 'ui.dart';

const classesTab = 0;
const calendarTab = 1;
const inboxTab = 2;
const accountTab = 3;

/// The four tabs of the signed-in app.
class MainShell extends StatefulWidget {
  const MainShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // Nothing is pushed to the phone yet, so coming back to the app is when news arrives.
  late final _lifecycle = AppLifecycleListener(onResume: () => _visited(widget.shell.currentIndex));

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _visited(int tab) => tabVisits.value = (tab, tabVisits.value.$2 + 1);

  void _select(int tab) {
    widget.shell.goBranch(tab);
    _visited(tab);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: widget.shell,
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: Center(
            heightFactor: 1,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 440),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: context.colors.primaryContainer,
                borderRadius: BorderRadius.circular(40),
              ),
              child: Row(
                children: [
                  for (final (i, (icon, label)) in const [
                    (Icons.school_outlined, 'Classes'),
                    (Icons.calendar_today_outlined, 'Calendar'),
                    (Icons.chat_bubble_outline, 'Inbox'),
                    (Icons.person_outline, 'Account'),
                  ].indexed)
                    Expanded(
                      child: _TabButton(
                        icon: icon,
                        label: label,
                        selected: i == widget.shell.currentIndex,
                        onTap: () => _select(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _TabButton extends StatelessWidget {
  const _TabButton({required this.icon, required this.label, required this.selected, required this.onTap});

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : context.colors.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? context.colors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(40),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 21, color: color),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
