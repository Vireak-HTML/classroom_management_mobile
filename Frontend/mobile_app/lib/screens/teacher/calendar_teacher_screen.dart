import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../role_selection_screen.dart';
import 'class_details_teacher_screen.dart';
import 'inbox_teacher_screen.dart';
import 'my_classes_teacher_screen.dart';
import 'new_event_teacher_screen.dart';

/// Figma: Teacher section / "Calendar (Teacher)" / node 829:190.
///
/// This file contains the Calendar screen only. It intentionally does not
/// include the Classes, Inbox, Account, or Student screens.
class CalendarTeacherScreen extends StatefulWidget {
  const CalendarTeacherScreen({super.key});

  @override
  State<CalendarTeacherScreen> createState() => _CalendarTeacherScreenState();
}

class _CalendarTeacherScreenState extends State<CalendarTeacherScreen> {
  // Initial values match the sample dates and schedule in the Figma design.
  DateTime _displayedMonth = DateTime(2026, 11);
  DateTime _selectedDate = DateTime(2026, 11, 4);

  void _changeMonth(int amount) {
    final nextMonth = DateTime(
      _displayedMonth.year,
      _displayedMonth.month + amount,
    );
    final lastDay = DateTime(nextMonth.year, nextMonth.month + 1, 0).day;
    final selectedDay = math.min(_selectedDate.day, lastDay);

    setState(() {
      _displayedMonth = nextMonth;
      _selectedDate = DateTime(nextMonth.year, nextMonth.month, selectedDay);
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

  String get _monthLabel {
    const months = <String>[
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[_displayedMonth.month - 1]} ${_displayedMonth.year}';
  }

  String _weekdayLabel(DateTime date) {
    const days = <String>['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    return days[date.weekday - 1];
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
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 48, 20, 160),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _CalendarHeader(),
                          const SizedBox(height: 16),
                          _MonthHeading(
                            monthLabel: _monthLabel,
                            onPrevious: () => _changeMonth(-1),
                            onNext: () => _changeMonth(1),
                          ),
                          const SizedBox(height: 16),
                          _WeekDateSelector(
                            dates: _weekDays(),
                            selectedDate: _selectedDate,
                            weekdayLabel: _weekdayLabel,
                            onDateSelected: (date) {
                              setState(() {
                                _selectedDate = date;
                                _displayedMonth = DateTime(date.year, date.month);
                              });
                            },
                          ),
                          const SizedBox(height: 16),
                          const Padding(
                            padding: EdgeInsets.only(left: 4, bottom: 8),
                            child: Text(
                              "Today's schedule",
                              style: TextStyle(
                                color: AppColors.onSurface,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                height: 1.0,
                              ),
                            ),
                          ),
                          _ScheduleRow(
                            startTime: '09:00 AM',
                            endTime: '10:30 AM',
                            room: 'ROOM 302',
                            title: 'Advanced Mathematics',
                            details: '24 students · Upcoming',
                            accentColor: AppColors.primary,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      const ClassDetailsTeacherScreen(
                                    className: 'Advanced Mathematics',
                                    periodLabel: 'Period 1',
                                    trackLabel: 'Honors',
                                    roomAndTeacher: 'Room 302 · Ms. Frizzle',
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          _ScheduleRow(
                            startTime: '11:30 AM',
                            endTime: '12:45 PM',
                            room: 'LAB A',
                            title: 'Physics 101',
                            details: '18 students',
                            accentColor: AppColors.amber,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      const ClassDetailsTeacherScreen(
                                    className: 'Physics 101',
                                    periodLabel: 'Period 2',
                                    trackLabel: 'Standard',
                                    roomAndTeacher: 'Lab A · Ms. Frizzle',
                                    hasAssignments: false,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          const _LunchBreakRow(),
                          const SizedBox(height: 16),
                          _ScheduleRow(
                            startTime: '02:30 PM',
                            endTime: '03:30 PM',
                            room: 'ROOM 405',
                            title: 'Computer Science',
                            details: '30 students',
                            accentColor: AppColors.success,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      const ClassDetailsTeacherScreen(
                                    className: 'Computer Science',
                                    periodLabel: 'Period 4',
                                    trackLabel: 'AP',
                                    roomAndTeacher: 'Room 405 · Ms. Frizzle',
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 24,
                    child: _TeacherCalendarNavigation(
                      onTap: (label) {
                        if (label == 'Classes') {
                          Navigator.of(context).pushReplacement(
                            PageRouteBuilder<void>(
                              pageBuilder: (context, animation, _) =>
                                  const MyClassesTeacherScreen(),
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
                            builder: (_) => const NewEventTeacherScreen(),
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
            Icons.calendar_month_outlined,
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
              fontSize: 24,
              fontWeight: FontWeight.w600,
              height: 1,
              letterSpacing: -0.45,
            ),
          ),
        ),
        const _TeacherAvatar(),
      ],
    );
  }
}

class _TeacherAvatar extends StatelessWidget {
  const _TeacherAvatar();

  @override
  Widget build(BuildContext context) {
    return Container(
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
    );
  }
}

class _MonthHeading extends StatelessWidget {
  const _MonthHeading({
    required this.monthLabel,
    required this.onPrevious,
    required this.onNext,
  });

  final String monthLabel;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                monthLabel,
                style: const TextStyle(
                  color: AppColors.onSurface,
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  height: 1.15,
                  letterSpacing: -0.35,
                ),
              ),
              const Text(
                '3 classes scheduled today',
                style: TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _MonthArrowButton(
          icon: Icons.chevron_left,
          onPressed: onPrevious,
          tooltip: 'Previous month',
        ),
        const SizedBox(width: 8),
        _MonthArrowButton(
          icon: Icons.chevron_right,
          onPressed: onNext,
          tooltip: 'Next month',
        ),
      ],
    );
  }
}

class _MonthArrowButton extends StatelessWidget {
  const _MonthArrowButton({
    required this.icon,
    required this.onPressed,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Tooltip(
            message: tooltip,
            child: Icon(icon, color: AppColors.onSurface, size: 22),
          ),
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

  bool _isSelected(DateTime date) {
    return date.year == selectedDate.year &&
        date.month == selectedDate.month &&
        date.day == selectedDate.day;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            offset: Offset(0, 4),
            blurRadius: 20,
          ),
        ],
      ),
      child: Row(
        children: dates.map((date) {
          final isSelected = _isSelected(date);
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Material(
                color: isSelected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () => onDateSelected(date),
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 64,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          weekdayLabel(date),
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white.withValues(alpha: 0.9)
                                : AppColors.onSurfaceVariant,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${date.day}',
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppColors.onSurface,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            height: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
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
    required this.startTime,
    required this.endTime,
    required this.room,
    required this.title,
    required this.details,
    required this.accentColor,
    this.onTap,
  });

  final String startTime;
  final String endTime;
  final String room;
  final String title;
  final String details;
  final Color accentColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 86,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 56,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  startTime,
                  maxLines: 1,
                  overflow: TextOverflow.visible,
                  style: const TextStyle(
                    color: AppColors.onSurface,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  endTime,
                  maxLines: 1,
                  overflow: TextOverflow.visible,
                  style: const TextStyle(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: FontWeight.w400,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 86,
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border(
                      left: BorderSide(color: accentColor, width: 3),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0A000000),
                        offset: Offset(0, 4),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        room,
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                          letterSpacing: 0.35,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.onSurface,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        details,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LunchBreakRow extends StatelessWidget {
  const _LunchBreakRow();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 14,
      child: Row(
        children: [
          const SizedBox(
            width: 56,
            child: Text(
              '1:00 PM',
              style: TextStyle(
                color: AppColors.onSurfaceVariant,
                fontSize: 10,
                fontWeight: FontWeight.w500,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                const Expanded(child: Divider(color: AppColors.divider, height: 1)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'Lunch break',
                    style: TextStyle(
                      color: AppColors.onSurfaceVariant.withValues(alpha: 0.85),
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      height: 1.1,
                    ),
                  ),
                ),
                const Expanded(child: Divider(color: AppColors.divider, height: 1)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TeacherCalendarNavigation extends StatelessWidget {
  const _TeacherCalendarNavigation({required this.onTap});

  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    const items = <_NavigationItemData>[
      _NavigationItemData('Classes', Icons.school_outlined),
      _NavigationItemData('Calendar', Icons.calendar_month_outlined),
      _NavigationItemData('Inbox', Icons.chat_bubble_outline),
      _NavigationItemData('Account', Icons.person_outline),
    ];

    return Container(
      height: 64,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: items.map((item) {
          final isActive = item.label == 'Calendar';
          return Expanded(
            child: Material(
              color: isActive ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                onTap: () => onTap(item.label),
                borderRadius: BorderRadius.circular(999),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      item.icon,
                      size: 20,
                      color: isActive ? Colors.white : AppColors.onSurfaceVariant,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.label,
                      style: TextStyle(
                        color: isActive ? Colors.white : AppColors.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        height: 1.1,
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

class _NavigationItemData {
  const _NavigationItemData(this.label, this.icon);

  final String label;
  final IconData icon;
}

class _FloatingAddButton extends StatelessWidget {
  const _FloatingAddButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      shape: const CircleBorder(),
      elevation: 8,
      shadowColor: AppColors.primary.withValues(alpha: 0.28),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: const SizedBox(
          width: 56,
          height: 56,
          child: Icon(Icons.add, color: Colors.white, size: 30),
        ),
      ),
    );
  }
}
