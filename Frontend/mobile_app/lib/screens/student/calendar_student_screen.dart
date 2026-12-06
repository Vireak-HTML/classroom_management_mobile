import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

class CalendarStudentScreen extends StatefulWidget {
  const CalendarStudentScreen({
    super.key,
    this.onAddEventTap,
    this.onScheduleItemTap,
    this.onNavigationTap,
  });

  final VoidCallback? onAddEventTap;
  final ValueChanged<String>? onScheduleItemTap;
  final ValueChanged<String>? onNavigationTap;

  @override
  State<CalendarStudentScreen> createState() => _CalendarStudentScreenState();
}

class _CalendarStudentScreenState extends State<CalendarStudentScreen> {
  DateTime _selectedDate = DateTime(2026, 11, 4);

  void _shiftWeek(int weeks) {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: weeks * 7));
    });
  }

  List<DateTime> _weekDays() {
    final monday = _selectedDate.subtract(
      Duration(days: _selectedDate.weekday - DateTime.monday),
    );
    return List<DateTime>.generate(
      5,
      (index) => monday.add(Duration(days: index)),
    );
  }

  String _weekRangeLabel(List<DateTime> days) {
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final first = days.first;
    final last = days.last;
    if (first.month == last.month) {
      return '${months[first.month - 1]} ${first.day} – ${last.day}, ${last.year}';
    }
    return '${months[first.month - 1]} ${first.day} – ${months[last.month - 1]} ${last.day}, ${last.year}';
  }

  String _weekdayLabel(DateTime date) {
    const labels = <String>['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    return labels[date.weekday - 1];
  }

  void _showNotLinkedNotice(String actionName) {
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
    final days = _weekDays();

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
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 160),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _CalendarHeader(),
                            const SizedBox(height: 18),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'This week',
                                        style: TextStyle(
                                          color: AppColors.onSurface,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.4,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _weekRangeLabel(days),
                                        style: const TextStyle(
                                          color: AppColors.onSurfaceVariant,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                _CircleNavButton(
                                  icon: Icons.chevron_left,
                                  onTap: () => _shiftWeek(-1),
                                ),
                                const SizedBox(width: 8),
                                _CircleNavButton(
                                  icon: Icons.chevron_right,
                                  onTap: () => _shiftWeek(1),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _WeekDateSelector(
                              dates: days,
                              selectedDate: _selectedDate,
                              weekdayLabel: _weekdayLabel,
                              onDateSelected: (date) {
                                setState(() => _selectedDate = date);
                              },
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              'TODAY',
                              style: TextStyle(
                                color: AppColors.onSurfaceVariant,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _ScheduleRow(
                              topTime: '09:00',
                              topPeriod: 'AM',
                              bottomTime: '10:30 AM',
                              subject: 'AP PHYSICS',
                              subjectColor: AppColors.primary,
                              title: 'Kinematics Review',
                              subtitle: 'Mr. Davis · Room 302',
                              onTap: () {
                                if (widget.onScheduleItemTap != null) {
                                  widget.onScheduleItemTap!(
                                    'Kinematics Review',
                                  );
                                } else {
                                  _showNotLinkedNotice('Kinematics Review');
                                }
                              },
                            ),
                            const SizedBox(height: 14),
                            _ScheduleRow(
                              topTime: '11:59',
                              topPeriod: 'PM',
                              bottomTime: 'Due',
                              subject: 'WORLD HISTORY',
                              subjectColor: AppColors.danger,
                              title: 'Cold War Essay Final Draft',
                              subtitle: 'Assignment due',
                              isDueHighlight: true,
                              onTap: () {
                                if (widget.onScheduleItemTap != null) {
                                  widget.onScheduleItemTap!(
                                    'Cold War Essay Final Draft',
                                  );
                                } else {
                                  _showNotLinkedNotice(
                                    'Cold War Essay Final Draft',
                                  );
                                }
                              },
                            ),
                            const SizedBox(height: 14),
                            const _LunchBreakRow(),
                            const SizedBox(height: 14),
                            _ScheduleRow(
                              topTime: '02:00',
                              topPeriod: 'PM',
                              bottomTime: '03:00 PM',
                              subject: 'CALCULUS BC',
                              subjectColor: AppColors.success,
                              title: 'Integration by Parts',
                              subtitle: 'Mrs. Smith · Room 105',
                              onTap: () {
                                if (widget.onScheduleItemTap != null) {
                                  widget.onScheduleItemTap!(
                                    'Integration by Parts',
                                  );
                                } else {
                                  _showNotLinkedNotice('Integration by Parts');
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 20,
                    bottom: 104,
                    child: Material(
                      color: AppColors.primary,
                      elevation: 8,
                      shadowColor: const Color(0x4D0050CB),
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: widget.onAddEventTap ??
                            () => _showNotLinkedNotice('Add event'),
                        customBorder: const CircleBorder(),
                        child: const SizedBox(
                          width: 56,
                          height: 56,
                          child: Icon(Icons.add, color: Colors.white, size: 30),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 24,
                    child: _StudentBottomNavigation(
                      selectedIndex: 1,
                      onTap: (label) {
                        if (widget.onNavigationTap != null) {
                          widget.onNavigationTap!(label);
                        } else if (label != 'Calendar') {
                          _showNotLinkedNotice(label);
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

class _CalendarHeader extends StatelessWidget {
  const _CalendarHeader();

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
            'Calendar',
            textAlign: TextAlign.center,
            style: TextStyle(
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

class _CircleNavButton extends StatelessWidget {
  const _CircleNavButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: const CircleBorder(),
      elevation: 1,
      shadowColor: const Color(0x14000000),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, size: 18, color: AppColors.onSurfaceVariant),
        ),
      ),
    );
  }
}

class _WeekDateSelector extends StatelessWidget {
  const _WeekDateSelector({
    required this.dates,
    required this.selectedDate,
    required this.weekdayLabel,
    required this.onDateSelected,
  });

  final List<DateTime> dates;
  final DateTime selectedDate;
  final String Function(DateTime) weekdayLabel;
  final ValueChanged<DateTime> onDateSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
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
      child: Row(
        children: dates.map((date) {
          final isSelected = date.year == selectedDate.year &&
              date.month == selectedDate.month &&
              date.day == selectedDate.day;
          return Expanded(
            child: GestureDetector(
              onTap: () => onDateSelected(date),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      weekdayLabel(date),
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : AppColors.onSurfaceVariant,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${date.day}',
                      style: TextStyle(
                        color: isSelected ? Colors.white : AppColors.onSurface,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ScheduleRow extends StatelessWidget {
  const _ScheduleRow({
    required this.topTime,
    required this.topPeriod,
    required this.bottomTime,
    required this.subject,
    required this.subjectColor,
    required this.title,
    required this.subtitle,
    this.isDueHighlight = false,
    required this.onTap,
  });

  final String topTime;
  final String topPeriod;
  final String bottomTime;
  final String subject;
  final Color subjectColor;
  final String title;
  final String subtitle;
  final bool isDueHighlight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final timeColor = isDueHighlight ? AppColors.danger : AppColors.onSurface;
    final subTimeColor =
        isDueHighlight ? AppColors.danger : AppColors.onSurfaceVariant;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 60,
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$topTime\n$topPeriod',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: timeColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  bottomTime,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: subTimeColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Material(
            color: isDueHighlight ? AppColors.dangerContainer : AppColors.card,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: isDueHighlight
                      ? null
                      : const [
                          BoxShadow(
                            color: Color(0x0A000000),
                            offset: Offset(0, 4),
                            blurRadius: 18,
                          ),
                        ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subject,
                      style: TextStyle(
                        color: subjectColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      style: TextStyle(
                        color: isDueHighlight
                            ? AppColors.danger
                            : AppColors.onSurface,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LunchBreakRow extends StatelessWidget {
  const _LunchBreakRow();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        SizedBox(
          width: 60,
          child: Text(
            '1:00 PM',
            textAlign: TextAlign.right,
            style: TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 11,
            ),
          ),
        ),
        SizedBox(width: 12),
        Expanded(child: Divider(color: Color(0xFFDDE3EF), thickness: 1)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            'Lunch break',
            style: TextStyle(
              color: AppColors.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(child: Divider(color: Color(0xFFDDE3EF), thickness: 1)),
      ],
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
