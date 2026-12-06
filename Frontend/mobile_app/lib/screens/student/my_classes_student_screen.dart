import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

class MyClassesStudentScreen extends StatelessWidget {
  const MyClassesStudentScreen({
    super.key,
    this.onReadDetailsTap,
    this.onEnterClassTap,
    this.onClassPageTap,
    this.onNavigationTap,
  });

  final VoidCallback? onReadDetailsTap;
  final ValueChanged<String>? onEnterClassTap;
  final ValueChanged<String>? onClassPageTap;
  final ValueChanged<String>? onNavigationTap;

  void _showNotLinkedNotice(BuildContext context, String actionName) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$actionName is not linked yet.'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final pageWidth = math.min(constraints.maxWidth, 440.0);

          return Center(
            child: SizedBox(
              width: pageWidth,
              height: constraints.maxHeight,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: SafeArea(
                      bottom: false,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 116),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _StudentHeader(title: 'My Classes'),
                            const SizedBox(height: 18),
                            _AnnouncementBanner(
                              badge: 'NEW',
                              title: 'Spring Spirit Week',
                              body:
                                  'Get ready for pajama day this Tuesday. Don\'t forget your class colors on Friday.',
                              onReadDetails: onReadDetailsTap ??
                                  () => _showNotLinkedNotice(
                                        context,
                                        'Read details',
                                      ),
                            ),
                            const SizedBox(height: 22),
                            const Text(
                              'Fall Semester',
                              style: TextStyle(
                                color: AppColors.onSurface,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.35,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              '3 classes today',
                              style: TextStyle(
                                color: AppColors.onSurfaceVariant,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _StudentClassCard(
                              accentColor: AppColors.success,
                              statusLabel: 'Ongoing',
                              statusBackground: AppColors.successContainer,
                              statusForeground: AppColors.success,
                              timeRange: '10:00 – 11:15 AM',
                              title: 'AP Biology',
                              subtitle: 'Dr. Aris · Lab 402',
                              buttonLabel: 'Enter Class →',
                              isPrimaryAction: true,
                              onActionTap: () {
                                if (onEnterClassTap != null) {
                                  onEnterClassTap!('AP Biology');
                                } else {
                                  _showNotLinkedNotice(
                                    context,
                                    'Enter Class',
                                  );
                                }
                              },
                            ),
                            const SizedBox(height: 14),
                            _StudentClassCard(
                              accentColor: AppColors.amber,
                              statusLabel: 'Upcoming',
                              statusBackground: AppColors.warningContainer,
                              statusForeground: AppColors.onWarning,
                              timeRange: '11:30 AM – 12:45 PM',
                              title: 'World History II',
                              subtitle: 'Mrs. Reynolds · Room 102',
                              buttonLabel: 'Class Page',
                              isPrimaryAction: false,
                              onActionTap: () {
                                if (onClassPageTap != null) {
                                  onClassPageTap!('World History II');
                                } else {
                                  _showNotLinkedNotice(context, 'Class Page');
                                }
                              },
                            ),
                            const SizedBox(height: 14),
                            _StudentClassCard(
                              accentColor: const Color(0xFF7C3AED),
                              statusLabel: 'Upcoming',
                              statusBackground: const Color(0xFFEDE9FE),
                              statusForeground: const Color(0xFF6D28D9),
                              timeRange: '1:30 – 2:45 PM',
                              title: 'Algebra 2',
                              subtitle: 'Ms. Chen · Room 104',
                              buttonLabel: 'Class Page',
                              isPrimaryAction: false,
                              onActionTap: () {
                                if (onClassPageTap != null) {
                                  onClassPageTap!('Algebra 2');
                                } else {
                                  _showNotLinkedNotice(context, 'Class Page');
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 24,
                    child: _StudentBottomNavigation(
                      selectedIndex: 0,
                      onTap: (label) {
                        if (onNavigationTap != null) {
                          onNavigationTap!(label);
                        } else if (label != 'Classes') {
                          _showNotLinkedNotice(context, label);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StudentHeader extends StatelessWidget {
  const _StudentHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.school_outlined,
            color: Colors.white,
            size: 22,
          ),
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.35,
            ),
          ),
        ),
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AppColors.primaryContainer,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const Text(
            'MF',
            style: TextStyle(
              color: AppColors.primaryDark,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _AnnouncementBanner extends StatelessWidget {
  const _AnnouncementBanner({
    required this.badge,
    required this.title,
    required this.body,
    required this.onReadDetails,
  });

  final String badge;
  final String title;
  final String body;
  final VoidCallback onReadDetails;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            badge,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.onSurface,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 42,
            child: FilledButton(
              onPressed: onReadDetails,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Read details'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentClassCard extends StatelessWidget {
  const _StudentClassCard({
    required this.accentColor,
    required this.statusLabel,
    required this.statusBackground,
    required this.statusForeground,
    required this.timeRange,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.isPrimaryAction,
    required this.onActionTap,
  });

  final Color accentColor;
  final String statusLabel;
  final Color statusBackground;
  final Color statusForeground;
  final String timeRange;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final bool isPrimaryAction;
  final VoidCallback onActionTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            offset: Offset(0, 4),
            blurRadius: 18,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: accentColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: statusBackground,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              statusLabel,
                              style: TextStyle(
                                color: statusForeground,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              timeRange,
                              style: const TextStyle(
                                color: AppColors.onSurfaceVariant,
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.onSurface,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.35,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              subtitle,
                              style: const TextStyle(
                                color: AppColors.onSurfaceVariant,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          SizedBox(
                            height: 40,
                            child: FilledButton(
                              onPressed: onActionTap,
                              style: FilledButton.styleFrom(
                                backgroundColor: isPrimaryAction
                                    ? AppColors.primary
                                    : AppColors.primaryContainer,
                                foregroundColor: isPrimaryAction
                                    ? Colors.white
                                    : AppColors.primary,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              child: Text(buttonLabel),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentBottomNavigation extends StatelessWidget {
  const _StudentBottomNavigation({
    required this.selectedIndex,
    required this.onTap,
  });

  final int selectedIndex;
  final ValueChanged<String> onTap;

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
                onTap: () => onTap(item.label),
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
