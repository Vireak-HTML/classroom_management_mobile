import 'package:material_ui/material_ui.dart';

class ClassRecipient {
  final String name;
  final int studentCount;

  const ClassRecipient({
    required this.name,
    required this.studentCount,
  });
}

class StudentRecipient {
  final String initials;
  final String name;

  const StudentRecipient({
    required this.initials,
    required this.name,
  });
}

class NewMessageScreen extends StatefulWidget {
  const NewMessageScreen({super.key});

  @override
  State<NewMessageScreen> createState() => _NewMessageScreenState();
}

class _NewMessageScreenState extends State<NewMessageScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  final List<String> _selectedRecipients = ['Bio 101-A'];
  String _searchQuery = '';

  static const Color _bgColor = Color(0xFFF6F8FC);
  static const Color _primaryBlue = Color(0xFF0052CC);
  static const Color _avatarBg = Color(0xFFD6E4FF);
  static const Color _textDark = Color(0xFF0F172A);
  static const Color _textMuted = Color(0xFF64748B);
  static const Color _borderGray = Color(0xFFCBD5E1);
  static const Color _dividerColor = Color(0xFFF1F5F9);

  final List<ClassRecipient> _classes = const [
    ClassRecipient(name: 'Bio 101-A', studentCount: 24),
    ClassRecipient(name: 'Bio 101-B', studentCount: 28),
  ];

  final List<StudentRecipient> _students = const [
    StudentRecipient(initials: 'AA', name: 'Avery Anderson'),
    StudentRecipient(initials: 'LV', name: 'Ly Vothana'),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _toggleRecipient(String name) {
    setState(() {
      if (_selectedRecipients.contains(name)) {
        _selectedRecipients.remove(name);
      } else {
        _selectedRecipients.add(name);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final filteredClasses = _classes
        .where((c) => c.name.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
    final filteredStudents = _students
        .where((s) => s.name.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            _buildRecipientChips(),
            const SizedBox(height: 12),
            _buildSearchBar(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                children: [
                  if (filteredClasses.isNotEmpty) ...[
                    const Padding(
                      padding: EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        'CLASSES',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: _textMuted,
                        ),
                      ),
                    ),
                    _buildCardContainer(
                      children: List.generate(filteredClasses.length, (index) {
                        final item = filteredClasses[index];
                        return Column(
                          children: [
                            _buildClassRow(item),
                            if (index < filteredClasses.length - 1)
                              const Divider(
                                height: 1,
                                thickness: 1,
                                color: _dividerColor,
                              ),
                          ],
                        );
                      }),
                    ),
                    const SizedBox(height: 18),
                  ],
                  if (filteredStudents.isNotEmpty) ...[
                    const Padding(
                      padding: EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        'STUDENTS',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: _textMuted,
                        ),
                      ),
                    ),
                    _buildCardContainer(
                      children: List.generate(filteredStudents.length, (index) {
                        final student = filteredStudents[index];
                        return Column(
                          children: [
                            _buildStudentRow(student),
                            if (index < filteredStudents.length - 1)
                              const Divider(
                                height: 1,
                                thickness: 1,
                                color: _dividerColor,
                              ),
                          ],
                        );
                      }),
                    ),
                  ],
                ],
              ),
            ),
            _buildComposerBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Navigator.maybePop(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.chevron_left_rounded,
                color: _textDark,
                size: 24,
              ),
            ),
          ),
          const Text(
            'New Message',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _textDark,
            ),
          ),
          Container(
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
        ],
      ),
    );
  }

  Widget _buildRecipientChips() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _borderGray),
              ),
              child: const Text(
                'To:',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _textDark,
                ),
              ),
            ),
            ..._selectedRecipients.map((recipient) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: _avatarBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      recipient,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _primaryBlue,
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => _toggleRecipient(recipient),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 15,
                        color: _primaryBlue,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(23),
          border: Border.all(color: _borderGray),
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (value) => setState(() => _searchQuery = value),
          style: const TextStyle(fontSize: 15, color: _textDark),
          decoration: const InputDecoration(
            hintText: 'Search students or classes',
            hintStyle: TextStyle(color: _textMuted, fontSize: 15),
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          ),
        ),
      ),
    );
  }

  Widget _buildCardContainer({required List<Widget> children}) {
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
      child: Column(children: children),
    );
  }

  Widget _buildClassRow(ClassRecipient item) {
    return InkWell(
      onTap: () => _toggleRecipient(item.name),
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                item.name,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: _textDark,
                ),
              ),
            ),
            Text(
              '${item.studentCount} students',
              style: const TextStyle(
                fontSize: 13.5,
                color: _textMuted,
              ),
            ),
            const SizedBox(width: 6),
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

  Widget _buildStudentRow(StudentRecipient student) {
    return InkWell(
      onTap: () => _toggleRecipient(student.name),
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: _avatarBg,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                student.initials,
                style: const TextStyle(
                  color: _primaryBlue,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                student.name,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: _textDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComposerBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: _borderGray),
              ),
              child: TextField(
                controller: _messageController,
                style: const TextStyle(fontSize: 15, color: _textDark),
                decoration: const InputDecoration(
                  hintText: 'Write a message',
                  hintStyle: TextStyle(color: _textMuted, fontSize: 15),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () {
              if (_messageController.text.trim().isEmpty) return;
              _messageController.clear();
            },
            child: Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: _primaryBlue,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_upward_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}