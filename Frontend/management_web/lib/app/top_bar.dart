import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api/api_service.dart';
import '../core/theme.dart';
import '../features/notifications/news.dart';
import '../features/notifications/notifications_panel.dart';
import '../features/search/search_field.dart';
import '../widgets/dialogs.dart';
import '../widgets/logo.dart';
import '../widgets/rows.dart';

/// Stays at the top of every page: the menu button, search, notifications and the account.
class TopBar extends StatelessWidget {
  final Uri uri;
  final bool compact;
  final bool menuOpen;
  final VoidCallback onMenu;

  const TopBar({super.key, required this.uri, required this.compact, required this.menuOpen, required this.onMenu});

  @override
  Widget build(BuildContext context) {
    final searching = uri.path == '/director/search';
    return Container(
      height: AppLayout.topBar,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        spacing: 6,
        children: [
          IconButton(
            tooltip: compact ? 'Open the menu' : (menuOpen ? 'Make the menu smaller' : 'Make the menu larger'),
            icon: Icon(menuOpen && !compact ? Icons.menu_open_rounded : Icons.menu_rounded),
            onPressed: onMenu,
          ),
          if (compact) ...[
            Logo(withName: MediaQuery.sizeOf(context).width >= 480),
            const Spacer(),
            IconButton(
              tooltip: 'Search',
              icon: const Icon(Icons.search_rounded),
              onPressed: () => context.go('/director/search'),
            ),
          ] else
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: SearchField(query: searching ? uri.queryParameters['q'] ?? '' : ''),
                ),
              ),
            ),
          ListenableBuilder(
            listenable: News.instance,
            builder: (context, _) {
              final unread = News.instance.unread;
              return IconButton(
                tooltip: unread == 0 ? 'Notifications' : 'Notifications, $unread not read yet',
                icon: Badge.count(
                  count: unread,
                  maxCount: 99,
                  isLabelVisible: unread > 0,
                  backgroundColor: AppColors.danger,
                  child: const Icon(Icons.notifications_none_rounded),
                ),
                onPressed: () => showNotifications(context),
              );
            },
          ),
          ListenableBuilder(
            listenable: ApiService.instance.profileChanges,
            builder: (_, _) => _AccountMenu(withName: !compact),
          ),
        ],
      ),
    );
  }
}

class _AccountMenu extends StatelessWidget {
  final bool withName;

  const _AccountMenu({required this.withName});

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await confirmAction(
      context,
      title: 'Sign out?',
      message: 'You will need to sign in again to see your branches.',
      action: 'Sign out',
      danger: false,
    );
    if (!confirmed) return;
    try {
      await ApiService.instance.logout();
    } catch (_) {
      // Signed out here in any case; the server ends an unused session by itself.
    }
    if (context.mounted) context.go('/signin');
  }

  @override
  Widget build(BuildContext context) {
    final api = ApiService.instance;
    return PopupMenuButton<void Function()>(
      tooltip: 'Your account',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      color: AppColors.surface,
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: () => context.go('/director/profile'),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            spacing: 12,
            children: [
              Initials(api.userName, photo: api.userPhoto, size: 40),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(api.userName, style: AppText.strong),
                    Text('${api.roleLabel}, ${api.branchLabel}', style: AppText.muted),
                    Text('View your profile', style: AppText.label.copyWith(color: AppColors.primary)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: () => context.go('/director/settings/security'),
          child: const Text('Password and security', style: AppText.body),
        ),
        PopupMenuItem(value: () => _signOut(context), child: const Text('Sign out', style: AppText.body)),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          spacing: 8,
          children: [
            Initials(api.userName, photo: api.userPhoto, size: 34),
            if (withName)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Text(api.userName, overflow: TextOverflow.ellipsis, style: AppText.strong),
              ),
            const Icon(Icons.expand_more_rounded, size: 18, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
