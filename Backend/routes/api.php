<?php

use App\Http\Controllers\Api\V1\AcademicsController;
use App\Http\Controllers\Api\V1\AnnouncementController;
use App\Http\Controllers\Api\V1\ApprovalController;
use App\Http\Controllers\Api\V1\AssignmentController;
use App\Http\Controllers\Api\V1\AttendanceController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\BranchController;
use App\Http\Controllers\Api\V1\BranchPermissionController;
use App\Http\Controllers\Api\V1\CalendarEventController;
use App\Http\Controllers\Api\V1\ChatAndNotificationController;
use App\Http\Controllers\Api\V1\ClassProgressController;
use App\Http\Controllers\Api\V1\ClassRosterController;
use App\Http\Controllers\Api\V1\DashboardController;
use App\Http\Controllers\Api\V1\FinanceController;
use App\Http\Controllers\Api\V1\PushController;
use App\Http\Controllers\Api\V1\ReportController;
use App\Http\Controllers\Api\V1\RolePermissionController;
use App\Http\Controllers\Api\V1\SchoolClassController;
use App\Http\Controllers\Api\V1\SettingsController;
use App\Http\Controllers\Api\V1\StaffController;
use App\Http\Controllers\Api\V1\StudentController;
use App\Http\Controllers\Api\V1\StudyGroupController;
use App\Http\Controllers\Api\V1\TwoStepController;
use App\Http\Controllers\Api\V1\UploadController;
use Illuminate\Support\Facades\Route;

// Public health check for Render (resolves to: /api/health)
Route::get('/health', function () {
    return response()->json([
        'status' => 'ok',
        'timestamp' => now()->toIso8601String(),
    ]);
});

// Versioned API routes (resolves to: /api/v1/...)
Route::prefix('v1')->group(function () {
    // For someone who opens the address itself in a browser
    Route::get('/', fn () => response()->json(['name' => 'ClassMaster API', 'version' => 'v1', 'status' => 'ok']));

    // Public Auth (rate limited to protect against brute-force / spam, see AppServiceProvider)
    Route::middleware('throttle:auth')->group(function () {
        Route::post('/auth/register', [AuthController::class, 'register'])->middleware('throttle:sign-up');
        Route::post('/auth/login', [AuthController::class, 'login']);
        Route::post('/auth/forgot-password', [AuthController::class, 'forgotPassword']);
        Route::post('/auth/reset-password', [AuthController::class, 'resetPassword']);
    });
    // Firebase's ID token in the Authorization header becomes one of our sessions
    Route::post('/auth/firebase', [AuthController::class, 'loginWithFirebase'])->middleware('throttle:firebase');
    Route::post('/auth/two-factor', [AuthController::class, 'loginWithCode'])->middleware('throttle:two-step');

    // All that a manager can use before setting up the two-step verification their school requires
    Route::middleware(['auth:sanctum', 'throttle:api'])->group(function () {
        Route::post('/auth/logout', [AuthController::class, 'logout']);
        Route::post('/auth/logout-all', [AuthController::class, 'logoutAll']);
        Route::get('/auth/me', [AuthController::class, 'me']);
        Route::middleware(['role:school_director,branch_manager', 'throttle:10,1,two-step-account'])->group(function () {
            Route::post('/account/two-factor', [TwoStepController::class, 'start']);
            Route::post('/account/two-factor/confirm', [TwoStepController::class, 'confirm']);
            Route::post('/account/two-factor/backup-codes', [TwoStepController::class, 'newBackupCodes']);
            Route::post('/account/two-factor/turn-off', [TwoStepController::class, 'turnOff']);
        });
    });

    Route::middleware(['auth:sanctum', 'throttle:api', 'two-step'])->group(function () {
        // Account & Preferences (All roles)
        Route::patch('/account/profile', [AuthController::class, 'updateProfile']);
        Route::post('/account/password', [AuthController::class, 'changePassword']);
        Route::patch('/account/preferences', [AuthController::class, 'updatePreferences']);
        Route::post('/account/avatar', [AuthController::class, 'updateAvatar'])->middleware('throttle:uploads');
        Route::delete('/account/avatar', [AuthController::class, 'removeAvatar']);
        Route::get('/account/sessions', [AuthController::class, 'sessions']);
        Route::put('/account/push', [PushController::class, 'update']);

        // File uploads: returns a URL to use as file_url / attachment_url
        Route::post('/uploads', [UploadController::class, 'store'])->middleware('throttle:uploads');

        // Announcements (readable by all authenticated roles, scoped in controller)
        Route::get('/announcements', [AnnouncementController::class, 'index']);
        Route::get('/announcements/{announcement}', [AnnouncementController::class, 'show']);
        Route::post('/announcements/{announcement}/read', [AnnouncementController::class, 'markRead']);

        // School Director & Branch Manager Web Portal. `permission` applies the Roles & Permissions
        // switches to Branch Managers; ",view" means read-only access is enough.
        Route::middleware('role:school_director,branch_manager')->group(function () {
            Route::get('/director/dashboard', [DashboardController::class, 'index']);
            Route::get('/director/search', [DashboardController::class, 'search']);

            Route::get('/branches', [BranchController::class, 'index']);
            Route::get('/branches/{branch}', [BranchController::class, 'show']);
            Route::get('/branches/{branch}/teachers', [BranchController::class, 'teachers'])->middleware('permission:manage_teachers_staff,view');
            Route::get('/branches/{branch}/students', [BranchController::class, 'students'])->middleware('permission:manage_students_enrollment,view');
            Route::get('/branches/{branch}/finance', [FinanceController::class, 'branch'])->middleware('permission:view_finance,view');
            Route::get('/branches/{branch}/permissions', [BranchPermissionController::class, 'index']);
            Route::put('/branches/{branch}/permissions', [BranchPermissionController::class, 'update'])->middleware('permission:manage_roles_permissions');
            Route::delete('/branches/{branch}/permissions', [BranchPermissionController::class, 'reset'])->middleware('permission:manage_roles_permissions');
            Route::post('/branches', [BranchController::class, 'store'])->middleware('role:school_director');
            Route::match(['put', 'patch'], '/branches/{branch}', [BranchController::class, 'update'])->middleware('permission:create_edit_branches');
            Route::delete('/branches/{branch}', [BranchController::class, 'destroy'])->middleware('role:school_director');

            Route::get('/approvals', [ApprovalController::class, 'index']);
            Route::post('/approvals', [ApprovalController::class, 'store']);
            Route::post('/approvals/{approval}/reply', [ApprovalController::class, 'reply']);
            Route::middleware('permission:approve_reject_requests')->group(function () {
                Route::post('/approvals/{approval}/approve', [ApprovalController::class, 'approve']);
                Route::post('/approvals/{approval}/reject', [ApprovalController::class, 'reject']);
                Route::post('/approvals/{approval}/ask-info', [ApprovalController::class, 'askInfo']);
            });

            Route::middleware('permission:manage_teachers_staff,view')->group(function () {
                Route::get('/staff', [StaffController::class, 'index']);
                Route::get('/staff/{staff}', [StaffController::class, 'show']);
            });
            // Checks "Hire new teachers" itself, because an approved hire request also allows it
            Route::post('/staff', [StaffController::class, 'store']);
            Route::middleware('permission:manage_teachers_staff')->group(function () {
                Route::match(['put', 'patch'], '/staff/{staff}', [StaffController::class, 'update']);
                Route::delete('/staff/{staff}', [StaffController::class, 'destroy']);
                Route::delete('/staff/{staff}/two-factor', [StaffController::class, 'resetTwoStep'])->middleware('role:school_director');
                Route::post('/staff/{staff}/password', [StaffController::class, 'setPassword']);
                Route::post('/staff/{staff}/invite', [StaffController::class, 'invite'])->middleware('throttle:30,1,invites');
            });

            Route::middleware('permission:manage_students_enrollment,view')->group(function () {
                Route::get('/students', [StudentController::class, 'index']);
                Route::get('/students/summary', [StudentController::class, 'summary']); // before /students/{student}
                Route::get('/students/{student}', [StudentController::class, 'show']);
            });
            Route::middleware('permission:manage_students_enrollment')->group(function () {
                Route::post('/students', [StudentController::class, 'store']);
                Route::match(['put', 'patch'], '/students/{student}', [StudentController::class, 'update']);
                Route::delete('/students/{student}', [StudentController::class, 'destroy']);
                Route::post('/students/{student}/password', [StudentController::class, 'setPassword']);
                Route::post('/students/{student}/invite', [StudentController::class, 'invite'])->middleware('throttle:30,1,invites');
            });

            Route::get('/academics', [AcademicsController::class, 'index']);

            Route::get('/reports', [ReportController::class, 'index']);
            Route::post('/reports', [ReportController::class, 'store'])->middleware('throttle:reports');
            Route::middleware('permission:export_reports')->group(function () {
                Route::post('/reports/export', [ReportController::class, 'export'])->middleware('throttle:reports');
                Route::get('/reports/schedules', [ReportController::class, 'schedules']); // before /reports/{report}
                Route::post('/reports/schedules', [ReportController::class, 'storeSchedule']);
                Route::delete('/reports/schedules/{schedule}', [ReportController::class, 'destroySchedule']);
                Route::get('/reports/{report}/download', [ReportController::class, 'download']);
            });
            Route::get('/reports/{report}', [ReportController::class, 'show']);

            Route::middleware('permission:view_finance,view')->group(function () {
                Route::get('/finance/summary', [FinanceController::class, 'summary']);
                Route::get('/finance/invoices', [FinanceController::class, 'invoices']);
                Route::get('/finance/invoices/{invoice}', [FinanceController::class, 'invoice']);
                Route::get('/finance/expenses', [FinanceController::class, 'expenses']);
            });
            Route::middleware('permission:edit_fee_structure')->group(function () {
                Route::post('/finance/invoices', [FinanceController::class, 'storeInvoice']);
                Route::delete('/finance/invoices/{invoice}', [FinanceController::class, 'destroyInvoice']);
                Route::post('/finance/invoices/{invoice}/pay', [FinanceController::class, 'recordPayment']);
                Route::post('/finance/expenses', [FinanceController::class, 'storeExpense']);
                Route::delete('/finance/expenses/{expense}', [FinanceController::class, 'destroyExpense']);
            });
            // Taking back a payment hides money that was received, so only the Director can.
            Route::delete('/finance/payments/{payment}', [FinanceController::class, 'destroyPayment'])->middleware('role:school_director');

            Route::middleware('permission:send_announcements')->group(function () {
                Route::post('/announcements', [AnnouncementController::class, 'store']);
                Route::post('/announcements/{announcement}/resend', [AnnouncementController::class, 'resend']);
                Route::delete('/announcements/{announcement}', [AnnouncementController::class, 'destroy']);
            });

            Route::get('/roles-permissions', [RolePermissionController::class, 'index']);
            Route::put('/roles-permissions', [RolePermissionController::class, 'update'])->middleware('role:school_director');

            Route::get('/settings/academic-years', [SettingsController::class, 'academicYears']);
            Route::get('/settings/school', [SettingsController::class, 'schoolSettings']);
            Route::middleware('role:school_director')->group(function () {
                Route::post('/settings/academic-years', [SettingsController::class, 'storeAcademicYear']);
                Route::patch('/settings/academic-years/{academicYear}', [SettingsController::class, 'updateAcademicYear']);
                Route::post('/settings/terms', [SettingsController::class, 'storeTerm']);
                Route::patch('/settings/terms/{term}', [SettingsController::class, 'updateTerm']);
                Route::put('/settings/school', [SettingsController::class, 'updateSchoolSettings']);
            });
        });

        // Teacher & Student Mobile App
        Route::get('/classes', [SchoolClassController::class, 'index']);
        Route::post('/classes', [SchoolClassController::class, 'store'])->middleware('role:teacher,school_director,branch_manager');
        Route::post('/classes/join', [ClassRosterController::class, 'join'])->middleware(['role:student', 'throttle:10,1,join-class']);
        Route::get('/classes/{schoolClass}', [SchoolClassController::class, 'show']);
        Route::patch('/classes/{schoolClass}', [SchoolClassController::class, 'update'])->middleware(['role:teacher,school_director,branch_manager', 'permission:create_classes_schedules']);
        Route::delete('/classes/{schoolClass}', [SchoolClassController::class, 'destroy'])->middleware(['role:teacher,school_director,branch_manager', 'permission:create_classes_schedules']);
        Route::post('/classes/{schoolClass}/students', [SchoolClassController::class, 'enrollStudents'])->middleware(['role:teacher,school_director,branch_manager', 'permission:manage_students_enrollment']);
        Route::get('/classes/{schoolClass}/overview', [ClassProgressController::class, 'overview']);
        Route::get('/classes/{schoolClass}/my-grades', [ClassProgressController::class, 'myGrades'])->middleware('role:student');
        Route::get('/classes/{schoolClass}/students', [ClassRosterController::class, 'index']);
        Route::get('/classes/{schoolClass}/students/{student}', [ClassRosterController::class, 'show'])->middleware('role:teacher,school_director,branch_manager');
        Route::post('/classes/{schoolClass}/invites', [ClassRosterController::class, 'invite'])->middleware(['role:teacher,school_director,branch_manager', 'permission:manage_students_enrollment', 'throttle:class-invites']);
        Route::post('/classes/{schoolClass}/students/import', [ClassRosterController::class, 'import'])->middleware(['role:teacher,school_director,branch_manager', 'permission:manage_students_enrollment']);
        Route::get('/classes/{schoolClass}/study-groups', [StudyGroupController::class, 'index']);
        Route::post('/classes/{schoolClass}/study-groups', [StudyGroupController::class, 'store'])->middleware('role:student');
        Route::post('/study-groups/{studyGroup}/join', [StudyGroupController::class, 'join'])->middleware('role:student');
        Route::delete('/study-groups/{studyGroup}/join', [StudyGroupController::class, 'leave'])->middleware('role:student');
        Route::get('/classes/{schoolClass}/materials', [SchoolClassController::class, 'materials']);
        Route::post('/classes/{schoolClass}/materials', [SchoolClassController::class, 'storeMaterial'])->middleware('role:teacher');
        Route::patch('/classes/{schoolClass}/materials/{material}', [SchoolClassController::class, 'updateMaterial'])->middleware('role:teacher');
        Route::delete('/classes/{schoolClass}/materials/{material}', [SchoolClassController::class, 'destroyMaterial'])->middleware('role:teacher');

        Route::get('/classes/{schoolClass}/attendance', [AttendanceController::class, 'index']);
        Route::post('/classes/{schoolClass}/attendance', [AttendanceController::class, 'submit'])->middleware('role:teacher');

        Route::get('/assignments', [AssignmentController::class, 'index']);
        Route::post('/assignments', [AssignmentController::class, 'store'])->middleware('role:teacher');
        Route::get('/assignments/summary', [AssignmentController::class, 'summary'])->middleware('role:teacher'); // before /assignments/{assignment}
        Route::get('/assignments/{assignment}', [AssignmentController::class, 'show']);
        Route::patch('/assignments/{assignment}', [AssignmentController::class, 'update'])->middleware('role:teacher');
        Route::get('/assignments/{assignment}/submissions', [AssignmentController::class, 'submissions'])->middleware('role:teacher');
        Route::post('/assignments/{assignment}/submit', [AssignmentController::class, 'submitWork'])->middleware('role:student');
        Route::delete('/assignments/{assignment}/submit', [AssignmentController::class, 'unsubmitWork'])->middleware('role:student');
        Route::post('/assignments/{assignment}/remind-missing', [AssignmentController::class, 'remindMissing'])->middleware(['role:teacher', 'throttle:5,1,remind-missing']);
        Route::post('/submissions/{submission}/grade', [AssignmentController::class, 'gradeSubmission'])->middleware('role:teacher');
        Route::get('/classes/{schoolClass}/grade-report', [AssignmentController::class, 'gradeReport'])->middleware('role:teacher');

        Route::get('/classes/{schoolClass}/grade-report/export', [AssignmentController::class, 'exportGradeReport'])->middleware('role:teacher');

        Route::get('/calendar', [CalendarEventController::class, 'feed']);
        Route::get('/calendar-events', [CalendarEventController::class, 'index']);
        Route::post('/calendar-events', [CalendarEventController::class, 'store']);
        Route::delete('/calendar-events/{calendarEvent}', [CalendarEventController::class, 'destroy']);

        // Shared Chat, Notifications & Support
        Route::get('/contacts', [ChatAndNotificationController::class, 'contacts']);
        Route::get('/conversations', [ChatAndNotificationController::class, 'conversations']);
        Route::post('/conversations', [ChatAndNotificationController::class, 'createConversation'])->middleware('throttle:messages');
        Route::get('/conversations/{conversation}/messages', [ChatAndNotificationController::class, 'messages']);
        Route::post('/conversations/{conversation}/messages', [ChatAndNotificationController::class, 'sendMessage'])->middleware('throttle:messages');

        Route::post('/conversations/{conversation}/read', [ChatAndNotificationController::class, 'markConversationRead']);

        Route::get('/notifications', [ChatAndNotificationController::class, 'notifications']);
        Route::post('/notifications/read-all', [ChatAndNotificationController::class, 'markAllNotificationsRead']);
        Route::post('/notifications/{notification}/read', [ChatAndNotificationController::class, 'markNotificationRead']);

        Route::get('/support/help-articles', [ChatAndNotificationController::class, 'helpArticles']);
        Route::get('/support/help-articles/{helpArticle}', [ChatAndNotificationController::class, 'helpArticle']);
        Route::post('/support/help-articles/{helpArticle}/feedback', [ChatAndNotificationController::class, 'helpArticleFeedback']);
        Route::post('/support/tickets', [ChatAndNotificationController::class, 'submitTicket'])->middleware('throttle:support');
    });
});
