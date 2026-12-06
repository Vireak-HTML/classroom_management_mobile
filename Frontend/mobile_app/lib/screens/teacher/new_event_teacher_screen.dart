import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';

class NewEventTeacherScreen extends StatefulWidget {
  const NewEventTeacherScreen({super.key});

  @override
  State<NewEventTeacherScreen> createState() => _NewEventTeacherScreenState();
}

class _NewEventTeacherScreenState extends State<NewEventTeacherScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _dateController =
      TextEditingController(text: 'Wed, Nov 4');
  final TextEditingController _startsController =
      TextEditingController(text: '09:00 AM');
  final TextEditingController _endsController =
      TextEditingController(text: '10:30 AM');

  String _selectedType = 'Class';
  String _repeatValue = 'Does not repeat';
  bool _remindBefore = true;

  static const List<String> _types = <String>[
    'Class',
    'Exam',
    'Meeting',
    'Reminder',
    'Other',
  ];

  static const List<String> _repeatOptions = <String>[
    'Does not repeat',
    'Every day',
    'Every week',
    'Every month',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _dateController.dispose();
    _startsController.dispose();
    _endsController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2026, 11, 4),
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null && mounted) {
      const weekdays = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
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
      _dateController.text =
          '${weekdays[picked.weekday - 1]}, ${months[picked.month - 1]} ${picked.day}';
    }
  }

  Future<void> _pickTime(TextEditingController controller) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked != null && mounted) {
      controller.text = picked.format(context);
    }
  }

  void _saveEvent() {
    final title = _titleController.text.trim().isEmpty
        ? _selectedType
        : _titleController.text.trim();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Saved event "$title".'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    Navigator.of(context).pop();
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
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                      child: _TopBar(
                        title: 'New Event',
                        onBack: () => Navigator.of(context).pop(),
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _FieldLabel('Title'),
                            const SizedBox(height: 8),
                            _OutlinedInput(
                              controller: _titleController,
                              hintText: 'e.g. Parent-teacher meeting',
                            ),
                            const SizedBox(height: 22),
                            const _FieldLabel('Type'),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _types.map((type) {
                                final selected = _selectedType == type;
                                return Material(
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.card,
                                  borderRadius: BorderRadius.circular(999),
                                  child: InkWell(
                                    onTap: () =>
                                        setState(() => _selectedType = type),
                                    borderRadius: BorderRadius.circular(999),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        border: Border.all(
                                          color: selected
                                              ? AppColors.primary
                                              : const Color(0xFFD0D6E2),
                                        ),
                                      ),
                                      child: Text(
                                        type,
                                        style: TextStyle(
                                          color: selected
                                              ? Colors.white
                                              : AppColors.onSurface,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 24),
                            const _FieldLabel('Date'),
                            const SizedBox(height: 8),
                            _OutlinedInput(
                              controller: _dateController,
                              hintText: 'Wed, Nov 4',
                              readOnly: true,
                              onTap: _pickDate,
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const _FieldLabel('Starts'),
                                      const SizedBox(height: 8),
                                      _OutlinedInput(
                                        controller: _startsController,
                                        hintText: '09:00 AM',
                                        readOnly: true,
                                        onTap: () =>
                                            _pickTime(_startsController),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const _FieldLabel('Ends'),
                                      const SizedBox(height: 8),
                                      _OutlinedInput(
                                        controller: _endsController,
                                        hintText: '10:30 AM',
                                        readOnly: true,
                                        onTap: () => _pickTime(_endsController),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            const _FieldLabel('Repeat'),
                            const SizedBox(height: 8),
                            Container(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              decoration: BoxDecoration(
                                color: AppColors.card,
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: const Color(0xFFD0D6E2)),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _repeatValue,
                                  isExpanded: true,
                                  icon: const Icon(
                                    Icons.keyboard_arrow_down,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                  style: const TextStyle(
                                    color: AppColors.onSurface,
                                    fontSize: 15,
                                  ),
                                  items: _repeatOptions
                                      .map(
                                        (option) => DropdownMenuItem<String>(
                                          value: option,
                                          child: Text(option),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() => _repeatValue = value);
                                    }
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 22),
                            Material(
                              color: AppColors.card,
                              borderRadius: BorderRadius.circular(16),
                              child: InkWell(
                                onTap: () => setState(
                                  () => _remindBefore = !_remindBefore,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    border:
                                        Border.all(color: AppColors.divider),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x08000000),
                                        offset: Offset(0, 4),
                                        blurRadius: 16,
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      const Expanded(
                                        child: Text(
                                          'Remind me 15 minutes before',
                                          style: TextStyle(
                                            color: AppColors.onSurface,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                      Checkbox(
                                        value: _remindBefore,
                                        activeColor: AppColors.primary,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        onChanged: (value) {
                                          setState(
                                            () =>
                                                _remindBefore = value ?? false,
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          onPressed: _saveEvent,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          child: const Text('Save event'),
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

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.onSurface,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _OutlinedInput extends StatelessWidget {
  const _OutlinedInput({
    required this.controller,
    required this.hintText,
    this.readOnly = false,
    this.onTap,
  });

  final TextEditingController controller;
  final String hintText;
  final bool readOnly;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      readOnly: readOnly,
      onTap: onTap,
      style: const TextStyle(
        color: AppColors.onSurface,
        fontSize: 15,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(
          color: AppColors.onSurfaceVariant,
          fontSize: 15,
        ),
        filled: true,
        fillColor: AppColors.card,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFD0D6E2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFD0D6E2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
      ),
    );
  }
}
