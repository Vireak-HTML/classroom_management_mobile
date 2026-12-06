import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../role_selection_screen.dart';
import 'attendance_teacher_screen.dart';
import 'calendar_teacher_screen.dart';
import 'class_details_teacher_screen.dart';
import 'inbox_teacher_screen.dart';
import 'new_class_teacher_screen.dart';

/// Figma: Teacher section / "My Classes (Teacher)" / node 829:113.
///
/// This file contains one screen only. The next Figma screens should be
/// implemented in their own files rather than being added to this widget.
class MyClassesTeacherScreen extends StatelessWidget {
  const MyClassesTeacherScreen({super.key});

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
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 48, 20, 150),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _TeacherHeader(),
                          const SizedBox(height: 16),
                          const _SessionHeading(
                            title: 'Morning Session',
                            subtitle: '2 classes today · 45 students total',
                          ),
                          const SizedBox(height: 16),
                          _ClassCard(
                            height: 161,
                            accentColor: AppColors.primary,
                            time: '08:30 AM – 10:00 AM',
                            timeBackground: AppColors.primaryContainer,
                            timeForeground: AppColors.primaryDark,
                            title: 'Advanced Mathematics',
                            location: 'Room 302',
                            studentCount: '24',
                            status: 'Present',
                            statusBackground: AppColors.successContainer,
                            statusForeground: AppColors.success,
                            footer: const _StudentAvatars(),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      const ClassDetailsTeacherScreen(
                                    className: 'Advanced Mathematics',
                                    periodLabel: 'Period 1',
                                    trackLabel: 'Honors',
                                    roomAndTeacher: 'Room 302 · Ms. Frizzle',
                                    hasAssignments: true,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          _ClassCard(
                            height: 177,
                            accentColor: AppColors.amber,
                            time: '10:15 AM – 11:45 AM',
                            timeBackground: AppColors.warningContainer,
                            timeForeground: AppColors.onWarning,
                            title: 'Physics 101',
                            location: 'Lab 4A',
                            studentCount: '0',
                            status: 'Not started',
                            statusBackground: AppColors.track,
                            statusForeground: AppColors.onSurfaceVariant,
                            footer: const _ClassActionFooter(),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      const ClassDetailsTeacherScreen(
                                    className: 'Physics 101',
                                    periodLabel: 'Period 2',
                                    trackLabel: 'Standard',
                                    roomAndTeacher: 'Lab 4A · Ms. Frizzle',
                                    hasAssignments: false,
                                  ),
                                ),
                              );
                            },
                            onStartClass: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      const AttendanceTeacherScreen(
                                    className: 'Physics 101',
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          const _SessionHeading(
                            title: 'Afternoon Session',
                            subtitle: 'Study Hall · Library · 1:00 PM',
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 24,
                    child: _TeacherBottomNavigation(
                      onTap: (label) {
                        if (label == 'Calendar') {
                          Navigator.of(context).pushReplacement(
                            PageRouteBuilder<void>(
                              pageBuilder: (context, animation, _) =>
                                  const CalendarTeacherScreen(),
                              transitionDuration: Duration.zero,
                              reverseTransitionDuration: Duration.zero,
                            ),
                          );
                        } else if (label == 'Inbox') {
                          Navigator.of(context).pushReplacement(
                            PageRouteBuilder<void>(
                              pageBuilder: (context, animation, _) =>
                                  const InboxTeacherScreen(),
                              transitionDuration: Duration.zero,
                              reverseTransitionDuration: Duration.zero,
                            ),
                          );
                        } else if (label == 'Account') {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute<void>(
                              builder: (_) => const RoleSelectionScreen(),
                            ),
                          );
                        }
                      },
                    ),
                  ),
                  Positioned(
                    right: 20,
                    bottom: 104,
                    child: _FloatingAddButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const NewClassTeacherScreen(),
                          ),
                        );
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

class _TeacherHeader extends StatelessWidget {
  const _TeacherHeader();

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
        const Expanded(
          child: Text(
            'ClassMaster',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.onSurface,
              fontSize: 24,
              fontWeight: FontWeight.w600,
              height: 1,
              letterSpacing: -0.45,
            ),
          ),
        ),
        const _InitialAvatar(
          initials: 'MF',
          size: 40,
          fontSize: 13,
        ),
      ],
    );
  }
}

class _SessionHeading extends StatelessWidget {
  const _SessionHeading({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.onSurface,
            fontSize: 22,
            fontWeight: FontWeight.w600,
            height: 1.1,
            letterSpacing: -0.35,
          ),
        ),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 14,
            fontWeight: FontWeight.w400,
            height: 1.15,
          ),
        ),
      ],
    );
  }
}

class _ClassCard extends StatelessWidget {
  const _ClassCard({
    required this.height,
    required this.accentColor,
    required this.time,
    required this.timeBackground,
    required this.timeForeground,
    required this.title,
    required this.location,
    required this.studentCount,
    required this.status,
    required this.statusBackground,
    required this.statusForeground,
    required this.footer,
    this.onTap,
    this.onStartClass,
  });

  final double height;
  final Color accentColor;
  final String time;
  final Color timeBackground;
  final Color timeForeground;
  final String title;
  final String location;
  final String studentCount;
  final String status;
  final Color statusBackground;
  final Color statusForeground;
  final Widget footer;
  final VoidCallback? onTap;
  final VoidCallback? onStartClass;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: height,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border(
              left: BorderSide(color: accentColor, width: 4),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A000000),
                offset: Offset(0, 4),
                blurRadius: 20,
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _ClassInformation(
                          time: time,
                          timeBackground: timeBackground,
                          timeForeground: timeForeground,
                          title: title,
                          location: location,
                        ),
                      ),
                      const SizedBox(width: 12),
                      _ClassStatus(
                        count: studentCount,
                        label: status,
                        background: statusBackground,
                        foreground: statusForeground,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: AppColors.divider,
                ),
                const SizedBox(height: 10),
                if (onStartClass == null)
                  footer
                else
                  _ClassActionFooter(onPressed: onStartClass!),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ClassInformation extends StatelessWidget {
  const _ClassInformation({
    required this.time,
    required this.timeBackground,
    required this.timeForeground,
    required this.title,
    required this.location,
  });

  final String time;
  final Color timeBackground;
  final Color timeForeground;
  final String title;
  final String location;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: timeBackground,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            time,
            maxLines: 1,
            style: TextStyle(
              color: timeForeground,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.onSurface,
            fontSize: 22,
            fontWeight: FontWeight.w600,
            height: 1.1,
            letterSpacing: -0.35,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          location,
          maxLines: 1,
          style: const TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 14,
            fontWeight: FontWeight.w400,
            height: 1.1,
          ),
        ),
      ],
    );
  }
}

class _ClassStatus extends StatelessWidget {
  const _ClassStatus({
    required this.count,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String count;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 61,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: background,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              count,
              style: TextStyle(
                color: foreground,
                fontSize: 22,
                fontWeight: FontWeight.w600,
                height: 1,
                letterSpacing: -0.2,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w400,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentAvatars extends StatelessWidget {
  const _StudentAvatars();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 76,
          height: 28,
          child: Stack(
            children: const [
              Positioned(left: 0, child: _InitialAvatar(initials: 'JD', size: 28, fontSize: 10, hasBorder: true)),
              Positioned(left: 20, child: _InitialAvatar(initials: 'AS', size: 28, fontSize: 10, hasBorder: true)),
              Positioned(left: 40, child: _InitialAvatar(initials: 'MK', size: 28, fontSize: 10, hasBorder: true)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          '+21 students',
          style: TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 14,
            fontWeight: FontWeight.w400,
            height: 1,
          ),
        ),
      ],
    );
  }
}

class _InitialAvatar extends StatelessWidget {
  const _InitialAvatar({
    required this.initials,
    required this.size,
    required this.fontSize,
    this.hasBorder = false,
  });

  final String initials;
  final double size;
  final double fontSize;
  final bool hasBorder;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        shape: BoxShape.circle,
        border: hasBorder ? Border.all(color: AppColors.card, width: 2) : null,
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          color: AppColors.primaryDark,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }
}

class _ClassActionFooter extends StatelessWidget {
  const _ClassActionFooter({this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          const Expanded(
            child: Text(
              '21 students enrolled',
              style: TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 14,
                fontWeight: FontWeight.w400,
                height: 1,
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: FilledButton(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                minimumSize: const Size(110, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
              child: const Text('Start Class'),
            ),
          ),
        ],
      ),
    );
  }
}

class _TeacherBottomNavigation extends StatelessWidget {
  const _TeacherBottomNavigation({required this.onTap});

  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    const items = <_NavigationItemData>[
      _NavigationItemData(label: 'Classes', icon: Icons.school_outlined),
      _NavigationItemData(label: 'Calendar', icon: Icons.calendar_today_outlined),
      _NavigationItemData(label: 'Inbox', icon: Icons.chat_bubble_outline),
      _NavigationItemData(label: 'Account', icon: Icons.person_outline),
    ];

    return Container(
      height: 64,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          for (var index = 0; index < items.length; index++)
            Expanded(
              child: _NavigationItem(
                item: items[index],
                selected: index == 0,
                onTap: () => onTap(items[index].label),
              ),
            ),
        ],
      ),
    );
  }
}

class _NavigationItemData {
  const _NavigationItemData({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavigationItemData item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : AppColors.onSurfaceVariant;

    return Material(
      color: selected ? AppColors.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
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
    );
  }
}

class _FloatingAddButton extends StatelessWidget {
  const _FloatingAddButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      elevation: 8,
      shadowColor: const Color(0x4D0050CB),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: const SizedBox(
          width: 56,
          height: 56,
          child: Icon(Icons.add, color: Colors.white, size: 32),
        ),
      ),
    );
  }
}
