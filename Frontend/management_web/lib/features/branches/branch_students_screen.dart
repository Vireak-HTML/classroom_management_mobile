import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/card.dart';
import '../students/students_table.dart';
import 'branch_page.dart';
import 'branches_api.dart';

class BranchStudentsScreen extends StatefulWidget {
  final int branchId;

  const BranchStudentsScreen({super.key, required this.branchId});

  @override
  State<BranchStudentsScreen> createState() => _BranchStudentsScreenState();
}

class _BranchStudentsScreenState extends State<BranchStudentsScreen> with ApiScreen, BranchScreen {
  List<Map<String, dynamic>> _students = [];

  @override
  int get branchId => widget.branchId;

  @override
  Future<VoidCallback> fetchTab() async {
    final students = await ApiService.instance.getBranchStudents(branchId);
    return () => _students = students;
  }

  @override
  Widget build(BuildContext context) => branchPage(
        tab: '/students',
        child: () => AppSection(
          title: 'Students in $branchName',
          child: StudentsTable(
            _students,
            withBranch: false,
            empty: 'No students in this branch yet.',
            onOpen: (id) => context.go('/director/students/$id'),
          ),
        ),
      );
}
