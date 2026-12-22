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
use App\Http\Controllers\Api\V1\ReportController;
use App\Http\Controllers\Api\V1\RolePermissionController;
use App\Http\Controllers\Api\V1\SchoolClassController;
use App\Http\Controllers\Api\V1\SettingsController;
use App\Http\Controllers\Api\V1\StaffController;
use App\Http\Controllers\Api\V1\StudentController;
use App\Http\Controllers\Api\V1\StudyGroupController;
use App\Http\Controllers\Api\V1\UploadController;
use Illuminate\Http\Request;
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
    // Public Auth (rate limited to protect against brute-force / spam)
    Route::middleware('throttle:10,1')->group(function () {
        Route::post('/auth/register', [AuthController::class, 'register']);
        Route::post('/auth/login', [AuthController::class, 'login']);
        Route::post('/auth/forgot-password', [AuthController::class, 'forgotPassword']);
        Route::post('/auth/reset-password', [AuthController::class, 'resetPassword']);
    });

    Route::middleware('auth:sanctum')->group(function () {
        Route::get('/user', function (Request $request) {
            return response()->json($request->user()->load('branch'));
        });

        // Account & Preferences (All roles)
        Route::post('/auth/logout', [AuthController::class, 'logout']);
        Route::post('/auth/logout-all', [AuthController::class, 'logoutAll']);
        Route::get('/auth/me', [AuthController::class, 'me']);
        Route::patch('/account/profile', [AuthController::class, 'updateProfile']);
        Route::post('/account/password', [AuthController::class, 'changePassword']);
        Route::patch('/account/two-factor', [AuthController::class, 'updateTwoFactor']);
        Route::patch('/account/preferences', [AuthController::class, 'updatePreferences']);
        Route::post('/account/avatar', [AuthController::class, 'updateAvatar'])->middleware('throttle:20,1,uploads');
        Route::delete('/account/avatar', [AuthController::class, 'removeAvatar']);
        Route::get('/account/sessions', [AuthController::class, 'sessions']);

        // File uploads: returns a URL to use as file_url / attachment_url
        Route::post('/uploads', [UploadController::class, 'store'])->middleware('throttle:20,1,uploads');

        // Announcements (readable by all authenticated roles, scoped in controller)
        Route::get('/announcements', [AnnouncementController::class, 'index']);
        Route::get('/announcements/{announcement}', [AnnouncementController::class, 'show']);
        Route::post('/announcements/{announcement}/read', [AnnouncementController::class, 'markRead']);

        // School Director & Branch Manager Web Portal
        Route::middleware('role:school_director,branch_manager')->group(function () {
            Route::get('/director/dashboard', [DashboardController::class, 'index']);
            Route::get('/director/search', [DashboardController::class, 'search']);

            Route::get('/branches', [BranchController::class, 'index']);
            Route::get('/branches/{branch}', [BranchController::class, 'show']);
            Route::get('/branches/{branch}/teachers', [BranchController::class, 'teachers']);
            Route::get('/branches/{branch}/students', [BranchController::class, 'students']);
            Route::get('/branches/{branch}/finance', [FinanceController::class, 'branch']);
            Route::get('/branches/{branch}/permissions', [BranchPermissionController::class, 'index']);
            Route::put('/branches/{branch}/permissions', [BranchPermissionController::class, 'update'])->middleware('role:school_director');
            Route::delete('/branches/{branch}/permissions', [BranchPermissionController::class, 'reset'])->middleware('role:school_director');
            Route::post('/branches', [BranchController::class, 'store'])->middleware('role:school_director');
            Route::match(['put', 'patch'], '/branches/{branch}', [BranchController::class, 'update'])->middleware('role:school_director');
            Route::delete('/branches/{branch}', [BranchController::class, 'destroy'])->middleware('role:school_director');

            Route::get('/approvals', [ApprovalController::class, 'index']);
            Route::post('/approvals', [ApprovalController::class, 'store']);
            Route::post('/approvals/{approval}/approve', [ApprovalController::class, 'approve'])->middleware('role:school_director');
            Route::post('/approvals/{approval}/reject', [ApprovalController::class, 'reject'])->middleware('role:school_director');
            Route::post('/approvals/{approval}/ask-info', [ApprovalController::class, 'askInfo'])->middleware('role:school_director');

            Route::apiResource('/staff', StaffController::class);
            Route::get('/students/summary', [StudentController::class, 'summary']); // before /students/{student}
            Route::apiResource('/students', StudentController::class);

            Route::get('/academics', [AcademicsController::class, 'index']);

            Route::post('/reports/export', [ReportController::class, 'export']);
            Route::get('/reports/schedules', [ReportController::class, 'schedules']); // before /reports/{report}
            Route::post('/reports/schedules', [ReportController::class, 'storeSchedule']);
            Route::delete('/reports/schedules/{schedule}', [ReportController::class, 'destroySchedule']);
            Route::get('/reports', [ReportController::class, 'index']);
            Route::post('/reports', [ReportController::class, 'store']);
            Route::get('/reports/{report}', [ReportController::class, 'show']);
            Route::get('/reports/{report}/download', [ReportController::class, 'download']);

            Route::get('/finance/summary', [FinanceController::class, 'summary']);
            Route::get('/finance/invoices', [FinanceController::class, 'invoices']);
            Route::post('/finance/invoices', [FinanceController::class, 'storeInvoice'])->middleware('role:school_director');
            Route::post('/finance/invoices/{invoice}/pay', [FinanceController::class, 'recordPayment'])->middleware('role:school_director');

            Route::post('/announcements', [AnnouncementController::class, 'store']);
            Route::post('/announcements/{announcement}/resend', [AnnouncementController::class, 'resend']);
            Route::delete('/announcements/{announcement}', [AnnouncementController::class, 'destroy']);

            Route::get('/roles-permissions', [RolePermissionController::class, 'index']);
            Route::put('/roles-permissions', [RolePermissionController::class, 'update'])->middleware('role:school_director');

            Route::get('/settings/academic-years', [SettingsController::class, 'academicYears']);
            Route::post('/settings/academic-years', [SettingsController::class, 'storeAcademicYear'])->middleware('role:school_director');
            Route::patch('/settings/academic-years/{academicYear}', [SettingsController::class, 'updateAcademicYear'])->middleware('role:school_director');
            Route::post('/settings/terms', [SettingsController::class, 'storeTerm'])->middleware('role:school_director');
            Route::patch('/settings/terms/{term}', [SettingsController::class, 'updateTerm'])->middleware('role:school_director');
            Route::get('/settings/school', [SettingsController::class, 'schoolSettings']);
            Route::put('/settings/school', [SettingsController::class, 'updateSchoolSettings'])->middleware('role:school_director');
        });

        // Teacher & Student Mobile App
        Route::get('/classes', [SchoolClassController::class, 'index']);
        Route::post('/classes', [SchoolClassController::class, 'store'])->middleware('role:teacher,school_director,branch_manager');
        Route::post('/classes/join', [ClassRosterController::class, 'join'])->middleware(['role:student', 'throttle:10,1,join-class']);
        Route::get('/classes/{schoolClass}', [SchoolClassController::class, 'show']);
        Route::patch('/classes/{schoolClass}', [SchoolClassController::class, 'update'])->middleware('role:teacher,school_director,branch_manager');
        Route::delete('/classes/{schoolClass}', [SchoolClassController::class, 'destroy'])->middleware('role:teacher,school_director,branch_manager');
        Route::post('/classes/{schoolClass}/students', [SchoolClassController::class, 'enrollStudents'])->middleware('role:teacher,school_director,branch_manager');
        Route::get('/classes/{schoolClass}/overview', [ClassProgressController::class, 'overview']);
        Route::get('/classes/{schoolClass}/my-grades', [ClassProgressController::class, 'myGrades'])->middleware('role:student');
        Route::get('/classes/{schoolClass}/students', [ClassRosterController::class, 'index']);
        Route::get('/classes/{schoolClass}/students/{student}', [ClassRosterController::class, 'show'])->middleware('role:teacher,school_director,branch_manager');
        Route::post('/classes/{schoolClass}/invites', [ClassRosterController::class, 'invite'])->middleware(['role:teacher,school_director,branch_manager', 'throttle:5,1,class-invites']);
        Route::post('/classes/{schoolClass}/students/import', [ClassRosterController::class, 'import'])->middleware('role:teacher,school_director,branch_manager');
        Route::get('/classes/{schoolClass}/study-groups', [StudyGroupController::class, 'index']);
        Route::post('/classes/{schoolClass}/study-groups', [StudyGroupController::class, 'store'])->middleware('role:student');
        Route::post('/study-groups/{studyGroup}/join', [StudyGroupController::class, 'join'])->middleware('role:student');
        Route::delete('/study-groups/{studyGroup}/join', [StudyGroupController::class, 'leave'])->middleware('role:student');
        Route::get('/classes/{schoolClass}/materials', [SchoolClassController::class, 'materials']);
        Route::post('/classes/{schoolClass}/materials', [SchoolClassController::class, 'storeMaterial'])->middleware('role:teacher');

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
        Route::post('/assignments/{assignment}/remind-missing', [AssignmentController::class, 'remindMissing'])->middleware('role:teacher');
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
        Route::post('/conversations', [ChatAndNotificationController::class, 'createConversation']);
        Route::get('/conversations/{conversation}/messages', [ChatAndNotificationController::class, 'messages']);
        Route::post('/conversations/{conversation}/messages', [ChatAndNotificationController::class, 'sendMessage']);

        Route::post('/conversations/{conversation}/read', [ChatAndNotificationController::class, 'markConversationRead']);

        Route::get('/notifications', [ChatAndNotificationController::class, 'notifications']);
        Route::post('/notifications/read-all', [ChatAndNotificationController::class, 'markAllNotificationsRead']);
        Route::post('/notifications/{notification}/read', [ChatAndNotificationController::class, 'markNotificationRead']);

        Route::get('/support/help-articles', [ChatAndNotificationController::class, 'helpArticles']);
        Route::get('/support/help-articles/{helpArticle}', [ChatAndNotificationController::class, 'helpArticle']);
        Route::post('/support/help-articles/{helpArticle}/feedback', [ChatAndNotificationController::class, 'helpArticleFeedback']);
        Route::post('/support/tickets', [ChatAndNotificationController::class, 'submitTicket']);
    });
});
