/// Answers of the API for every page, with names long enough to test the layout.
final _branch = {
  'id': 3,
  'name': 'Kampong Chhnang Riverside Campus',
  'city': 'Kampong Chhnang',
  'address': '125 National Road 5, near the central market',
  'status': 'needs_attention',
  'students_count': 412,
  'teachers_count': 31,
  'classes_count': 18,
  'student_capacity': 500,
  'attendance_target': 95,
  'manager_email': 'sokunthea.chanthavong@kampongchhnang.school.test',
  'grade_levels': ['Grade 7', 'Grade 8', 'Grade 9'],
};
final _person = {'id': 4, 'name': 'Sokunthea Chanthavong-Rattanakosin'};
final _teacher = {
  ..._person,
  'role': 'branch_manager',
  'subject': 'Mathematics and Computer Science',
  'email': 'sokunthea.chanthavong@kampongchhnang.school.test',
  'branch': _branch,
  'branch_id': 3,
  'classes_count': 6,
  'attendance_rate': 91.5,
  'start_date': '2024-09-01',
  'two_factor_enabled': true,
  'invited_at': '2026-12-01T08:00:00Z',
  'teaching_classes': [
    {'name': 'Grade 9 Mathematics, morning group', 'students_count': 34, 'average_grade': 78.4, 'attendance_rate': 91.5},
  ],
  'leave_requests': [
    {
      'title': 'Leave: Sokunthea Chanthavong-Rattanakosin',
      'needed_from': '2026-11-02',
      'needed_until': '2026-11-06',
      'requester': _person,
      'status': 'approved',
    },
  ],
};
final _student = {
  'id': 5,
  'name': 'Vichheka Phommachanh-Keomany',
  'first_name': 'Vichheka',
  'last_name': 'Phommachanh-Keomany',
  'student_code': 'CM-2026-0005',
  'email': 'vichheka.phommachanh@students.school.test',
  'guardian_email': 'guardian.of.vichheka@example.test',
  'guardian_phone': '+855 12 345 678',
  'grade_level': 'Grade 9',
  'branch': _branch,
  'branch_id': 3,
  'attendance_rate': 82,
  'average_grade': 74.5,
  'letter': 'C',
  'status': 'needs_attention',
  'missing_work': 3,
  'absences': 7,
  'grades_by_subject': [
    {'subject': 'Mathematics and Computer Science', 'average': 74.5},
    {'subject': 'Khmer', 'average': 88},
  ],
};
final _request = {
  'id': 7,
  'type': 'hire',
  'title': 'New hire: Mathematics and Computer Science',
  'status': 'pending',
  'branch': _branch,
  'branch_id': 3,
  'requester': _person,
  'position_or_subject': 'Mathematics and Computer Science',
  'needed_from': '2027-01-04',
  'reason': 'Two classes have had no teacher for the subject since the start of the term.',
  'created_at': '2026-12-20T08:00:00Z',
};
final _announcement = {
  'id': 6,
  'title': 'Parent meeting on Friday afternoon in the main hall',
  'message': 'Please tell the parents of your class about the meeting on Friday at 14:00.',
  'audience': 'teachers',
  'branch_id': 3,
  'status': 'sent',
  'sent_at': '2026-12-20T08:00:00Z',
  'delivery': {'delivered': 31, 'read': 12, 'not_read': 19},
};
final _report = {
  'id': 9,
  'type': 'attendance',
  'title': 'Attendance summary',
  'branch': _branch,
  'creator': _person,
  'created_at': '2026-12-20T08:00:00Z',
  'data': {
    'summary': {
      'average_attendance': 91.5,
      'target': 95,
      'best_branch': {'branch': 'Kampong Chhnang Riverside Campus', 'attendance': 96},
      'lowest_branch': {'branch': 'Kep', 'attendance': 88},
      'days_below_target': 4,
    },
    'trend': [
      {'week_of': '2026-11-30', 'attendance': 88},
      {'week_of': '2026-12-07', 'attendance': 96},
    ],
    'columns': ['branch', 'attendance', 'late', 'absent', 'target', 'status'],
    'rows': [
      {
        'branch': 'Kampong Chhnang Riverside Campus',
        'attendance': 88,
        'late': 3.5,
        'absent': 8.5,
        'target': 95,
        'status': 'needs_attention',
      },
    ],
  },
};
final _finance = {
  'collection_rate': 84.2,
  'outstanding': 125400.5,
  'monthly_collected': [
    {'month': '2026-10', 'collected': 124000},
    {'month': '2026-11', 'collected': 98250},
    {'month': '2026-12', 'collected': 0},
  ],
};
final _invoice = {
  'id': 20,
  'branch': _branch,
  'branch_id': 3,
  'student': _student,
  'student_id': 5,
  'title': 'Term 2 fees, books and the school uniform',
  'amount': 1249.5,
  'paid_amount': 400.25,
  'due_date': '2026-11-15T00:00:00.000000Z',
  'status': 'partial',
  'payments': [
    {'id': 31, 'amount': 400.25, 'paid_at': '2026-11-02T05:00:00Z', 'recorder': _person},
  ],
};
final _expense = {
  'id': 41,
  'branch': _branch,
  'branch_id': 3,
  'category': 'Maintenance',
  'description': 'Repair of the roof above the science laboratory after the storm',
  'amount': 1249.5,
  'incurred_on': '2026-11-15T00:00:00.000000Z',
};
final _distribution = [
  {'grade': 'A', 'min': 90, 'max': 100, 'percent': 20},
  {'grade': 'B', 'min': 80, 'max': 89, 'percent': 45},
  {'grade': 'F', 'min': 0, 'max': 79, 'percent': 35},
];

final sampleRoutes = <String, Object?>{
  'GET /director/dashboard': {
    'kpis': {'students': 1244, 'teachers': 86, 'attendance_today': 91.5, 'average_grade': 78.4, 'attendance_target': 95},
    'branches': [_branch, _branch],
    'pending_approvals': [_request],
    'pending_approvals_count': 1,
  },
  'GET /branches': [
    _branch,
    {..._branch, 'id': 8, 'name': 'Kep', 'status': 'on_track'},
  ],
  'GET /branches/3': _branch,
  'GET /branches/3/teachers': [_teacher],
  'GET /branches/3/students': [_student],
  'GET /branches/3/finance': {
    ..._finance,
    'collected': 668000,
    'by_grade_level': [
      {'grade_level': 'Grade 9', 'collection_rate': 71},
    ],
  },
  'GET /branches/3/permissions': [
    {
      'permission_key': 'view_finance',
      'label': 'View fees, invoices and expenses of the branch',
      'allowed': true,
      'is_override': true,
    },
  ],
  'GET /approvals': [
    _request,
    {..._request, 'id': 8, 'type': 'budget', 'title': 'Budget: Lab equipment', 'amount': 1500},
    {..._request, 'id': 10, 'status': 'approved'},
  ],
  'GET /staff': [
    _teacher,
    {..._teacher, 'id': 12, 'name': 'Dara Sok', 'role': 'teacher', 'branch_id': 8},
  ],
  'GET /staff/4': _teacher,
  'GET /students': [
    _student,
    {..._student, 'id': 11, 'name': 'Ana Chan', 'grade_level': 'Grade 7'},
  ],
  'GET /students/summary': {'enrolled': 1244, 'new_this_term': 38, 'attendance_concerns': 12, 'average_grade': 78.4},
  'GET /students/5': _student,
  'GET /academics': {
    'average_by_subject': [
      {'subject': 'Mathematics and Computer Science', 'average': 74.5},
    ],
    'grade_distribution': _distribution,
    'by_branch': [
      {
        'branch': 'Kampong Chhnang Riverside Campus',
        'subjects': [
          {'subject': 'Mathematics and Computer Science', 'average': 74.5},
        ],
      },
      {
        'branch': 'Kep',
        'subjects': [
          {'subject': 'Mathematics and Computer Science', 'average': 81},
        ],
      },
    ],
  },
  'GET /finance/summary': {
    ..._finance,
    'fees_collected': 668000,
    'expenses': 412000,
    'by_branch': [
      {
        'branch_id': 3,
        'branch': 'Kampong Chhnang Riverside Campus',
        'collected': 668000,
        'outstanding': 125400.5,
        'overdue': 45000,
        'collection_rate': 84.2,
      },
    ],
  },
  'GET /finance/invoices': [
    _invoice,
    {..._invoice, 'id': 21, 'paid_amount': 1249.5, 'status': 'paid'},
  ],
  'GET /finance/invoices/20': _invoice,
  'GET /finance/expenses': [_expense],
  'GET /reports': [_report],
  'GET /reports/9': _report,
  'GET /reports/schedules': [
    {
      'id': 2,
      'report_type': 'finance',
      'frequency': 'weekly',
      'day': 'Wednesday',
      'time': '08:00',
      'next_run_at': '2026-12-30T08:00:00Z',
      'recipient_email': 'sokunthea.chanthavong@kampongchhnang.school.test',
      'branch': _branch,
    },
  ],
  'GET /announcements': [_announcement],
  'GET /announcements/6': _announcement,
  'GET /notifications': [
    {
      'id': 1,
      'title': 'New request from Kampong Chhnang Riverside Campus',
      'body': 'New hire: Mathematics and Computer Science',
      'created_at': '2026-12-20T08:00:00Z',
      'read_at': null,
    },
  ],
  'GET /roles-permissions': [
    {
      'permission_key': 'view_finance',
      'label': 'View fees, invoices and expenses of the branch',
      'director_allowed': true,
      'director_scope': 'all_branches',
      'branch_manager_allowed': true,
      'branch_manager_scope': 'view_only',
    },
  ],
  'GET /settings/school': {
    'school_profile': {'school_name': 'Kampong Chhnang International School', 'contact_email': 'office@school.test'},
    'grade_levels': ['Grade 7', 'Grade 8', 'Grade 9'],
    'grading_scale': [
      {'grade': 'A', 'min': 90, 'max': 100, 'meaning': 'Excellent, above what is expected'},
      {'grade': 'F', 'min': 0, 'max': 49, 'meaning': 'Fail'},
    ],
    'security': <String, Object?>{},
  },
  'GET /settings/academic-years': [
    {
      'id': 1,
      'label': '2026 to 2027',
      'is_current': true,
      'terms': [
        {'id': 1, 'name': 'Term 1', 'starts_at': '2026-09-01', 'ends_at': '2026-12-24', 'status': 'active'},
      ],
    },
  ],
  'GET /account/sessions': [
    {'device': 'Chrome on Windows', 'is_current': true, 'last_active_at': '2026-12-20T08:00:00Z'},
  ],
  'GET /auth/me': {
    'id': 1,
    'name': 'Test User',
    'email': 'sokunthea.chanthavong@kampongchhnang.school.test',
    'avatar_url': 'https://files.test/me.jpg',
    'role': 'school_director',
    'notification_preferences': <String, Object?>{},
  },
  'GET /director/search': {
    'students': [_student],
    'teachers': [_teacher],
    'classes': [
      {'id': 1, 'name': 'Grade 9 Mathematics, morning group', 'subject': 'Mathematics', 'teacher': _person},
    ],
  },
};

/// Every address that shows a page of its own.
const samplePages = [
  '/director/dashboard',
  '/director/branches',
  '/director/branches/add',
  '/director/branches/3',
  '/director/branches/3/teachers',
  '/director/branches/3/students',
  '/director/branches/3/finance',
  '/director/branches/3/permissions',
  '/director/approvals',
  '/director/approvals?status=rejected',
  '/director/approvals/10/staff',
  '/director/approvals/10/class',
  '/director/staff',
  '/director/staff/add',
  '/director/staff/4',
  '/director/staff/4/edit',
  '/director/students',
  '/director/students/add',
  '/director/students/5',
  '/director/students/5/edit',
  '/director/academics',
  '/director/academics/classes/add',
  '/director/finance',
  '/director/finance/invoices',
  '/director/finance/invoices?show=all',
  '/director/finance/invoices/add',
  '/director/finance/invoices/20',
  '/director/finance/expenses',
  '/director/reports',
  '/director/reports/9',
  '/director/announcements',
  '/director/announcements/6',
  '/director/roles-permissions',
  '/director/profile',
  '/director/settings',
  '/director/settings/grading',
  '/director/settings/academic-year',
  '/director/settings/notifications',
  '/director/settings/security',
  '/director/search?q=mathematics',
  '/forgot-password',
  '/check-email',
  '/reset-password?token=a&email=b%40c.test&invite=1',
  '/two-step-setup',
];
