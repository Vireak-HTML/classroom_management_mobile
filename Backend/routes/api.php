<?php

use App\Http\Controllers\Api\V1\AcademicsAndReportsController;
use App\Http\Controllers\Api\V1\AnnouncementController;
use App\Http\Controllers\Api\V1\ApprovalController;
use App\Http\Controllers\Api\V1\AssignmentController;
use App\Http\Controllers\Api\V1\AttendanceController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\BranchController;
use App\Http\Controllers\Api\V1\CalendarEventController;
use App\Http\Controllers\Api\V1\ChatAndNotificationController;
use App\Http\Controllers\Api\V1\DashboardController;
use App\Http\Controllers\Api\V1\FinanceController;
use App\Http\Controllers\Api\V1\RolePermissionController;
use App\Http\Controllers\Api\V1\SchoolClassController;
use App\Http\Controllers\Api\V1\SettingsController;
use App\Http\Controllers\Api\V1\StaffController;
use App\Http\Controllers\Api\V1\StudentController;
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

        // Announcements (readable by all authenticated roles, scoped in controller)
        Route::get('/announcements', [AnnouncementController::class, 'index']);
        Route::get('/announcements/{announcement}', [AnnouncementController::class, 'show']);

        // School Director & Branch Manager Web Portal
        Route::middleware('role:school_director,branch_manager')->group(function () {
            Route::get('/director/dashboard', [DashboardController::class, 'index']);
            Route::get('/director/search', [DashboardController::class, 'search']);

            Route::get('/branches', [BranchController::class, 'index']);
            Route::get('/branches/{branch}', [BranchController::class, 'show']);
            Route::get('/branches/{branch}/teachers', [BranchController::class, 'teachers']);
            Route::get('/branches/{branch}/students', [BranchController::class, 'students']);
            Route::post('/branches', [BranchController::class, 'store'])->middleware('role:school_director');
            Route::match(['put', 'patch'], '/branches/{branch}', [BranchController::class, 'update'])->middleware('role:school_director');
            Route::delete('/branches/{branch}', [BranchController::class, 'destroy'])->middleware('role:school_director');

            Route::get('/approvals', [ApprovalController::class, 'index']);
            Route::post('/approvals', [ApprovalController::class, 'store']);
            Route::post('/approvals/{approval}/approve', [ApprovalController::class, 'approve'])->middleware('role:school_director');
            Route::post('/approvals/{approval}/reject', [ApprovalController::class, 'reject'])->middleware('role:school_director');
            Route::post('/approvals/{approval}/ask-info', [ApprovalController::class, 'askInfo'])->middleware('role:school_director');

            Route::apiResource('/staff', StaffController::class);
            Route::apiResource('/students', StudentController::class);

            Route::get('/academics', [AcademicsAndReportsController::class, 'academics']);
            Route::post('/reports/export', [AcademicsAndReportsController::class, 'exportReport']);

            Route::get('/finance/summary', [FinanceController::class, 'summary']);
            Route::post('/finance/invoices', [FinanceController::class, 'storeInvoice'])->middleware('role:school_director');
            Route::post('/finance/invoices/{invoice}/pay', [FinanceController::class, 'recordPayment'])->middleware('role:school_director');

            Route::post('/announcements', [AnnouncementController::class, 'store']);

            Route::get('/roles-permissions', [RolePermissionController::class, 'index']);
            Route::put('/roles-permissions', [RolePermissionController::class, 'update'])->middleware('role:school_director');

            Route::get('/settings/academic-years', [SettingsController::class, 'academicYears']);
            Route::post('/settings/terms', [SettingsController::class, 'storeTerm'])->middleware('role:school_director');
            Route::get('/settings/school', [SettingsController::class, 'schoolSettings']);
            Route::put('/settings/school', [SettingsController::class, 'updateSchoolSettings'])->middleware('role:school_director');
        });

        // Teacher & Student Mobile App
        Route::get('/classes', [SchoolClassController::class, 'index']);
        Route::post('/classes', [SchoolClassController::class, 'store'])->middleware('role:teacher,school_director,branch_manager');
        Route::get('/classes/{schoolClass}', [SchoolClassController::class, 'show']);
        Route::patch('/classes/{schoolClass}', [SchoolClassController::class, 'update'])->middleware('role:teacher,school_director,branch_manager');
        Route::delete('/classes/{schoolClass}', [SchoolClassController::class, 'destroy'])->middleware('role:teacher,school_director,branch_manager');
        Route::post('/classes/{schoolClass}/students', [SchoolClassController::class, 'enrollStudents'])->middleware('role:teacher,school_director,branch_manager');
        Route::get('/classes/{schoolClass}/materials', [SchoolClassController::class, 'materials']);
        Route::post('/classes/{schoolClass}/materials', [SchoolClassController::class, 'storeMaterial'])->middleware('role:teacher');
        Route::patch('/classes/{schoolClass}/materials/{material}', [SchoolClassController::class, 'updateMaterial'])->middleware('role:teacher');
        Route::delete('/classes/{schoolClass}/materials/{material}', [SchoolClassController::class, 'destroyMaterial'])->middleware('role:teacher');

        Route::get('/classes/{schoolClass}/attendance', [AttendanceController::class, 'index']);
        Route::post('/classes/{schoolClass}/attendance', [AttendanceController::class, 'submit'])->middleware('role:teacher');

        Route::get('/assignments', [AssignmentController::class, 'index']);
        Route::post('/assignments', [AssignmentController::class, 'store'])->middleware('role:teacher');
        Route::get('/assignments/{assignment}/submissions', [AssignmentController::class, 'submissions'])->middleware('role:teacher');
        Route::post('/assignments/{assignment}/submit', [AssignmentController::class, 'submitWork'])->middleware('role:student');
        Route::delete('/assignments/{assignment}/submit', [AssignmentController::class, 'unsubmitWork'])->middleware('role:student');
        Route::post('/assignments/{assignment}/remind-missing', [AssignmentController::class, 'remindMissing'])->middleware('role:teacher');
        Route::post('/submissions/{submission}/grade', [AssignmentController::class, 'gradeSubmission'])->middleware('role:teacher');
        Route::get('/classes/{schoolClass}/grade-report', [AssignmentController::class, 'gradeReport'])->middleware('role:teacher');

        Route::get('/calendar-events', [CalendarEventController::class, 'index']);
        Route::post('/calendar-events', [CalendarEventController::class, 'store']);
        Route::delete('/calendar-events/{calendarEvent}', [CalendarEventController::class, 'destroy']);

        // Shared Chat, Notifications & Support
        Route::get('/conversations', [ChatAndNotificationController::class, 'conversations']);
        Route::post('/conversations', [ChatAndNotificationController::class, 'createConversation']);
        Route::get('/conversations/{conversation}/messages', [ChatAndNotificationController::class, 'messages']);
        Route::post('/conversations/{conversation}/messages', [ChatAndNotificationController::class, 'sendMessage']);

        Route::get('/notifications', [ChatAndNotificationController::class, 'notifications']);
        Route::post('/notifications/{notification}/read', [ChatAndNotificationController::class, 'markNotificationRead']);

        Route::get('/support/help-articles', [ChatAndNotificationController::class, 'helpArticles']);
        Route::post('/support/tickets', [ChatAndNotificationController::class, 'submitTicket']);
    });
});
