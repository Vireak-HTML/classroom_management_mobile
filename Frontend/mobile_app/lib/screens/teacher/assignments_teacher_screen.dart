import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import 'new_assignment_teacher_screen.dart';
import 'submissions_teacher_screen.dart';

class AssignmentsTeacherScreen extends StatefulWidget {
  const AssignmentsTeacherScreen({super.key});

  @override
  State<AssignmentsTeacherScreen> createState() =>
      _AssignmentsTeacherScreenState();
}

class _AssignmentsTeacherScreenState extends State<AssignmentsTeacherScreen> {
  String _selectedTab = 'Active';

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
              child: SafeArea(
                child: Stack(
                  children: [
                    Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                          child: _TopBar(
                            title: 'Assignments',
                            onBack: () => Navigator.of(context).pop(),
                          ),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Row(
                                  children: [
                                    Expanded(
                                      child: _HighlightCard(
                                        value: '12',
                                        title: 'To grade',
                                        subtitle: 'Due today',
                                        background: AppColors.primaryContainer,
                                        valueColor: AppColors.primaryDark,
                                        subtitleColor: AppColors.danger,
                                      ),
                                    ),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: _HighlightCard(
                                        value: '104',
                                        title: 'Graded',
                                        subtitle: '+8 this week',
                                        background: AppColors.successContainer,
                                        valueColor: AppColors.success,
                                        subtitleColor: AppColors.success,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      _FilterChipPill(
                                        label: 'Active',
                                        selected: _selectedTab == 'Active',
                                        onTap: () => setState(
                                          () => _selectedTab = 'Active',
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      _FilterChipPill(
                                        label: 'Drafts (3)',
                                        selected: _selectedTab == 'Drafts',
                                        onTap: () => setState(
                                          () => _selectedTab = 'Drafts',
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      _FilterChipPill(
                                        label: 'Graded',
                                        selected: _selectedTab == 'Graded',
                                        onTap: () => setState(
                                          () => _selectedTab = 'Graded',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 18),
                                if (_selectedTab != 'Drafts') ...[
                                  Text(
                                    _selectedTab == 'Graded'
                                        ? 'GRADED ASSIGNMENTS'
                                        : 'ACTIVE ASSIGNMENTS',
                                    style: const TextStyle(
                                      color: AppColors.onSurfaceVariant,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  _AssignmentCard(
                                    badgeText: 'Due today',
                                    badgeBg: AppColors.dangerContainer,
                                    badgeFg: AppColors.danger,
                                    accentColor: AppColors.danger,
                                    title: 'Photosynthesis Essay',
                                    className: 'Bio 101-A',
                                    progress: 18 / 24,
                                    progressLabel: '18/24 turned in',
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              const SubmissionsTeacherScreen(
                                            assignmentTitle:
                                                'Photosynthesis Essay',
                                            subtitle: 'Bio 101-A · Due today',
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  _AssignmentCard(
                                    badgeText: 'Due Friday',
                                    badgeBg: AppColors.primaryContainer,
                                    badgeFg: AppColors.primaryDark,
                                    accentColor: AppColors.primary,
                                    title: 'Cellular Mitosis Lab',
                                    className: 'Bio 101-B',
                                    progress: 5 / 28,
                                    progressLabel: '5/28 turned in',
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              const SubmissionsTeacherScreen(
                                            assignmentTitle:
                                                'Cellular Mitosis Lab',
                                            subtitle: 'Bio 101-B · Due Friday',
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 20),
                                ],
                                if (_selectedTab != 'Graded') ...[
                                  const Text(
                                    'DRAFTS · 3',
                                    style: TextStyle(
                                      color: AppColors.onSurfaceVariant,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  _DraftRowCard(
                                    title: 'Chapter 4 Quiz',
                                    subtitle: 'Last edited 2 hours ago',
                                    onEdit: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              const NewAssignmentTeacherScreen(
                                            initialTitle: 'Chapter 4 Quiz',
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    Positioned(
                      right: 20,
                      bottom: 24,
                      child: Material(
                        color: AppColors.primary,
                        elevation: 8,
                        shadowColor: const Color(0x4D0050CB),
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    const NewAssignmentTeacherScreen(),
                              ),
                            );
                          },
                          customBorder: const CircleBorder(),
                          child: const SizedBox(
                            width: 56,
                            height: 56,
                            child: Icon(
                              Icons.add,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Material(
          color: AppColors.card,
          shape: const CircleBorder(),
          elevation: 2,
          shadowColor: const Color(0x14000000),
          child: InkWell(
            onTap: onBack,
            customBorder: const CircleBorder(),
            child: const SizedBox(
              width: 40,
              height: 40,
              child: Icon(
                Icons.chevron_left,
                color: AppColors.onSurface,
                size: 24,
              ),
            ),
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

class _HighlightCard extends StatelessWidget {
  const _HighlightCard({
    required this.value,
    required this.title,
    required this.subtitle,
    required this.background,
    required this.valueColor,
    required this.subtitleColor,
  });

  final String value;
  final String title;
  final String subtitle;
  final Color background;
  final Color valueColor;
  final Color subtitleColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 30,
              fontWeight: FontWeight.w700,
              height: 1.05,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: TextStyle(
              color: valueColor,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            subtitle,
            style: TextStyle(
              color: subtitleColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.card,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? AppColors.primary : const Color(0xFFD0D6E2),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _AssignmentCard extends StatelessWidget {
  const _AssignmentCard({
    required this.badgeText,
    required this.badgeBg,
    required this.badgeFg,
    required this.accentColor,
    required this.title,
    required this.className,
    required this.progress,
    required this.progressLabel,
    required this.onTap,
  });

  final String badgeText;
  final Color badgeBg;
  final Color badgeFg;
  final Color accentColor;
  final String title;
  final String className;
  final double progress;
  final String progressLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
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
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        color: badgeFg,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.more_vert,
                    color: AppColors.onSurfaceVariant,
                    size: 18,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                className,
                style: const TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: AppColors.track,
                  valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                progressLabel,
                style: const TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DraftRowCard extends StatelessWidget {
  const _DraftRowCard({
    required this.title,
    required this.subtitle,
    required this.onEdit,
  });

  final String title;
  final String subtitle;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A000000),
                offset: Offset(0, 4),
                blurRadius: 16,
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.onSurface,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Text(
                'Edit',
                style: TextStyle(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
