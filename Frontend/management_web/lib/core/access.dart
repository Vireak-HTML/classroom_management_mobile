import 'api/api_service.dart';

/// Which pages the signed-in person may open. The API checks everything again; the portal only
/// hides what would be refused.
extension PageAccess on ApiService {
  bool canOpen(String path) {
    final parts = path.split('/').skip(2).toList(); // "/director/staff/4" is [staff, 4]
    return switch (parts) {
      ['dashboard', ...] => can('view_branch_dashboard', view: true) || can('view_school_dashboard', view: true),
      ['branches', 'add'] => isDirector,
      ['staff', 'add'] => can('hire_new_teachers'),
      ['staff', _, 'edit'] => can('manage_teachers_staff'),
      ['students', 'add'] || ['students', _, 'edit'] => can('manage_students_enrollment'),
      ['academics', 'classes', 'add'] => can('create_classes_schedules'),
      ['finance', 'invoices', 'add'] =>
        can('edit_fee_structure') && can('manage_students_enrollment', view: true), // to choose the student
      ['staff', ...] || ['branches', _, 'teachers'] => can('manage_teachers_staff', view: true),
      ['students', ...] || ['branches', _, 'students'] => can('manage_students_enrollment', view: true),
      ['finance', ...] || ['branches', _, 'finance'] => can('view_finance', view: true),
      _ => true,
    };
  }

  String get homeRoute => canOpen('/director/dashboard') ? '/director/dashboard' : '/director/branches';
}
