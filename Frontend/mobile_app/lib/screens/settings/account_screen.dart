import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../dialog/sign_out_dialog.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  int _selectedNavIndex = 3;

  static const Color _bgColor = Color(0xFFF6F8FC);
  static const Color _primaryBlue = Color(0xFF0052CC);
  static const Color _avatarBg = Color(0xFFD6E4FF);
  static const Color _navPillBg = Color(0xFFDCE8FD);
  static const Color _textDark = Color(0xFF0F172A);
  static const Color _textMuted = Color(0xFF64748B);
  static const Color _dividerColor = Color(0xFFF1F5F9);
  static const Color _dangerRed = Color(0xFFDC2626);


  String _accountBase(BuildContext context) {
    final loc = GoRouterState.of(context).uri.toString();
    return loc.startsWith('/student') ? '/student' : '/teacher';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                    child: Column(
                      children: [
                        _buildProfileCard(),
                        const SizedBox(height: 14),
                        _buildStatsRow(),
                        const SizedBox(height: 14),
                        _buildMenuCard(),
                        const SizedBox(height: 14),
                        _buildSignOutCard(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: _buildBottomNav(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Center(
            child: Text(
              'Account',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: _textDark,
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: _avatarBg,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Text(
                'MF',
                style: TextStyle(
                  color: _primaryBlue,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(
              color: _avatarBg,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Text(
              'MF',
              style: TextStyle(
                color: _primaryBlue,
                fontWeight: FontWeight.w800,
                fontSize: 22,
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Ms. Frizzle',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: _textDark,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Teacher · educator@school.edu',
            style: TextStyle(
              fontSize: 13.5,
              color: _textMuted,
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: () => context.push('${_accountBase(context)}/account/edit-profile'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Edit profile',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(child: _buildStatCard('4', 'Classes')),
        const SizedBox(width: 12),
        Expanded(child: _buildStatCard('12', 'To grade')),
        const SizedBox(width: 12),
        Expanded(child: _buildStatCard('104', 'Graded')),
      ],
    );
  }

  Widget _buildStatCard(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _primaryBlue,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: _textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildMenuRow(
            title: 'Notifications',
            trailingText: '3 new',
            onTap: () => context.push('${_accountBase(context)}/inbox/notifications'),
          ),
          const Divider(height: 1, thickness: 1, color: _dividerColor),
          _buildMenuRow(
            title: 'Settings',
            onTap: () => context.push('${_accountBase(context)}/account/settings'),
          ),
          const Divider(height: 1, thickness: 1, color: _dividerColor),
          _buildMenuRow(
            title: 'Help & support',
            onTap: () => context.push('${_accountBase(context)}/account/settings/help-support'),
          ),
        ],
      ),
    );
  }

  Widget _buildSignOutCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: _buildMenuRow(
        title: 'Sign out',
        titleColor: _dangerRed,
        onTap: () async {
          final confirmed = await showSignOutDialog(context);
          if (confirmed == true && mounted) {
            context.go('/auth');
          }
        },
      ),
    );
  }

  Widget _buildMenuRow({
    required String title,
    String? trailingText,
    Color titleColor = _textDark,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: titleColor,
                ),
              ),
            ),
            if (trailingText != null) ...[
              Text(
                trailingText,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: _textMuted,
                ),
              ),
              const SizedBox(width: 6),
            ],
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: _textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    const items = [
      (icon: Icons.school_outlined, label: 'Classes'),
      (icon: Icons.calendar_today_outlined, label: 'Calendar'),
      (icon: Icons.chat_bubble_outline_rounded, label: 'Inbox'),
      (icon: Icons.person_outline_rounded, label: 'Account'),
    ];

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: _navPillBg,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Row(
        children: List.generate(items.length, (index) {
          final isSelected = _selectedNavIndex == index;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedNavIndex = index),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? _primaryBlue : Colors.transparent,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      items[index].icon,
                      size: 20,
                      color: isSelected ? Colors.white : _textDark,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      items[index].label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white : _textDark,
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