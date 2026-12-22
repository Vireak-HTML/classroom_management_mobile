import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'web_notifications_panel.dart';
import 'web_sign_out_dialog.dart';

class DirectorColors {
  static const Color bg = Color(0xFFF6F8FC);
  static const Color primaryBlue = Color(0xFF0052CC);
  static const Color lightBlueBg = Color(0xFFE8F0FE);
  static const Color chipBlueBg = Color(0xFFD6E4FF);
  static const Color textDark = Color(0xFF0F172A);
  static const Color textMuted = Color(0xFF64748B);
  static const Color borderGray = Color(0xFFE2E8F0);
  static const Color inputBorder = Color(0xFFCBD5E1);
  static const Color divider = Color(0xFFF1F5F9);
  static const Color greenText = Color(0xFF15803D);
  static const Color greenBg = Color(0xFF86EFAC);
  static const Color redText = Color(0xFFB91C1C);
  static const Color redBg = Color(0xFFFECACA);
  static const Color amberText = Color(0xFF92400E);
  static const Color amberBg = Color(0xFFFDE68A);
}

class DirectorShell extends StatelessWidget {
  final String activeNav;
  final String title;
  final String subtitle;
  final Widget? headerAction;
  final Widget child;
  final ValueChanged<String>? onNavSelected;

  const DirectorShell({
    super.key,
    required this.activeNav,
    required this.title,
    required this.subtitle,
    this.headerAction,
    required this.child,
    this.onNavSelected,
  });

  static const List<({String label, IconData icon})> _navItems = [
    (label: 'Dashboard', icon: Icons.grid_view_rounded),
    (label: 'Branches', icon: Icons.apartment_rounded),
    (label: 'Approvals', icon: Icons.check_circle_outline_rounded),
    (label: 'Staff', icon: Icons.people_outline_rounded),
    (label: 'Students', icon: Icons.school_outlined),
    (label: 'Academics', icon: Icons.menu_book_outlined),
    (label: 'Finance', icon: Icons.attach_money_rounded),
    (label: 'Reports', icon: Icons.bar_chart_rounded),
    (label: 'Announcements', icon: Icons.chat_bubble_outline_rounded),
    (label: 'Roles & Permissions', icon: Icons.shield_outlined),
    (label: 'Settings', icon: Icons.settings_outlined),
  ];

  static const Map<String, String> _routeMap = {
    'Dashboard': '/director/dashboard',
    'Branches': '/director/branches',
    'Approvals': '/director/approvals',
    'Staff': '/director/staff',
    'Students': '/director/students',
    'Academics': '/director/academics',
    'Finance': '/director/finance',
    'Reports': '/director/reports',
    'Announcements': '/director/announcements',
    'Roles & Permissions': '/director/roles-permissions',
    'Settings': '/director/settings',
  };

  void _handleNav(BuildContext context, String label) {
    if (onNavSelected != null) {
      onNavSelected!(label);
      return;
    }
    final route = _routeMap[label];
    if (route != null) {
      Navigator.of(context).pushReplacementNamed(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DirectorColors.bg,
      body: Row(
        children: [
          _buildSidebar(context),
          Expanded(
            child: Column(
              children: [
                _buildTopBar(context),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(28, 8, 28, 28),
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar(BuildContext context) {
    final api = ApiService.instance;
    return Container(
      width: 240,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          right: BorderSide(color: DirectorColors.borderGray),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: DirectorColors.primaryBlue,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'ClassMaster',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: DirectorColors.textDark,
                  ),
                ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: DirectorColors.lightBlueBg,
              borderRadius: BorderRadius.circular(12),
            ),
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Signed in as',
                  style: TextStyle(
                    fontSize: 11,
                    color: DirectorColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  api.roleLabel,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: DirectorColors.textDark,
                  ),
                ),
                Text(
                  api.branchLabel,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: DirectorColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ValueListenableBuilder<int>(
              valueListenable: api.pendingApprovalsCount,
              builder: (context, pendingCount, _) {
                return ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: _navItems.where((item) => api.canOpen(_routeMap[item.label]!)).map((item) {
                    final isSelected = item.label == activeNav;
                    final badge = item.label == 'Approvals' && pendingCount > 0 ? pendingCount : null;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: InkWell(
                        onTap: () => _handleNav(context, item.label),
                        borderRadius: BorderRadius.circular(22),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? DirectorColors.primaryBlue
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                item.icon,
                                size: 18,
                                color: isSelected
                                    ? Colors.white
                                    : DirectorColors.textMuted,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  item.label,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? Colors.white
                                        : DirectorColors.textDark,
                                  ),
                                ),
                              ),
                              if (badge != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.white
                                        : DirectorColors.redBg,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '$badge',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: isSelected
                                          ? DirectorColors.primaryBlue
                                          : DirectorColors.redText,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
          const Divider(height: 1, color: DirectorColors.divider),
          InkWell(
            onTap: () async {
              final confirmed = await showWebSignOutDialog(context);
              if (confirmed == true) {
                try {
                  await api.logout();
                } catch (_) {}
                if (context.mounted) {
                  Navigator.of(context).pushNamedAndRemoveUntil('/signin', (_) => false);
                }
              }
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: DirectorColors.chipBlueBg,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      api.userInitials,
                      style: const TextStyle(
                        color: DirectorColors.primaryBlue,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          api.userName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: DirectorColors.textDark,
                          ),
                        ),
                        const Text(
                          'Sign out',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: DirectorColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 22, 28, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: DirectorColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: DirectorColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 240,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: DirectorColors.inputBorder),
            ),
            child: TextField(
              onSubmitted: (query) {
                final trimmed = query.trim();
                if (trimmed.isNotEmpty) {
                  Navigator.of(context).pushReplacementNamed(
                    '/director/search',
                    arguments: trimmed,
                  );
                }
              },
              style: const TextStyle(fontSize: 13, color: DirectorColors.textDark),
              decoration: const InputDecoration(
                hintText: 'Search students, teachers, classes',
                hintStyle: TextStyle(
                  fontSize: 12.5,
                  color: DirectorColors.textMuted,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          InkWell(
            onTap: () => showDialog(
              context: context,
              builder: (_) => Dialog(
                backgroundColor: Colors.transparent,
                child: WebNotificationsPanel(
                  onClose: () => Navigator.of(context).pop(),
                ),
              ),
            ),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                size: 20,
                color: DirectorColors.textDark,
              ),
            ),
          ),
          if (headerAction != null) ...[
            const SizedBox(width: 10),
            headerAction!,
          ],
        ],
      ),
    );
  }
}

class DirectorCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const DirectorCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class DirectorKpiCard extends StatelessWidget {
  final String label;
  final String value;
  final String delta;
  final String deltaContext;
  final Color deltaBg;
  final Color deltaText;

  const DirectorKpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.delta,
    required this.deltaContext,
    required this.deltaBg,
    required this.deltaText,
  });

  @override
  Widget build(BuildContext context) {
    return DirectorCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: DirectorColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: DirectorColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: deltaBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  delta,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: deltaText,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  deltaContext,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: DirectorColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class DirectorPill extends StatelessWidget {
  final String text;
  final Color bgColor;
  final Color textColor;

  const DirectorPill({
    super.key,
    required this.text,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}

class DirectorProgressBar extends StatelessWidget {
  final double progress;
  final Color color;

  const DirectorProgressBar({
    super.key,
    required this.progress,
    this.color = DirectorColors.primaryBlue,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        value: progress.clamp(0.0, 1.0),
        minHeight: 7,
        backgroundColor: const Color(0xFFE2E8F0),
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }
}

class DirectorErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const DirectorErrorCard({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return DirectorCard(
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: DirectorColors.redText),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 13.5, color: DirectorColors.textDark),
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: DirectorColors.primaryBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class DirectorLoadingState extends StatelessWidget {
  const DirectorLoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 64),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class DirectorEmptyState extends StatelessWidget {
  final String message;

  const DirectorEmptyState({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return DirectorCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: Text(
            message,
            style: const TextStyle(fontSize: 13.5, color: DirectorColors.textMuted),
          ),
        ),
      ),
    );
  }
}

Widget statusPillFor(String? status) {
  final label = humanizeStatus(status);
  return switch (status) {
    'on_track' || 'approved' || 'active' || 'sent' || 'paid' => DirectorPill(
        text: label,
        bgColor: DirectorColors.greenBg,
        textColor: DirectorColors.greenText,
      ),
    'needs_attention' || 'at_risk' || 'needs_info' || 'rejected' || 'overdue' => DirectorPill(
        text: label,
        bgColor: DirectorColors.redBg,
        textColor: DirectorColors.redText,
      ),
    'watch' || 'on_leave' || 'pending' || 'partial' || 'unpaid' => DirectorPill(
        text: label,
        bgColor: DirectorColors.amberBg,
        textColor: DirectorColors.amberText,
      ),
    _ => DirectorPill(
        text: label,
        bgColor: DirectorColors.chipBlueBg,
        textColor: DirectorColors.primaryBlue,
      ),
  };
}
