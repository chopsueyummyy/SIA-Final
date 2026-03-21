<?php
require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/helpers.php';
require_once __DIR__ . '/../config/database.php';

$pdo = getDb();
$filter = $_GET['filter'] ?? 'all';

$dateCondA = "1=1"; 
$dateCondSub = "1=1";

if ($filter === 'today') {
    $dateCondA = "DATE(a.submitted_at) = CURDATE()";
    $dateCondSub = "DATE(submitted_at) = CURDATE()";
} elseif ($filter === 'week') {
    $dateCondA = "YEARWEEK(a.submitted_at, 1) = YEARWEEK(CURDATE(), 1)";
    $dateCondSub = "YEARWEEK(submitted_at, 1) = YEARWEEK(CURDATE(), 1)";
} elseif ($filter === 'month') {
    $dateCondA = "YEAR(a.submitted_at) = YEAR(CURDATE()) AND MONTH(a.submitted_at) = MONTH(CURDATE())";
    $dateCondSub = "YEAR(submitted_at) = YEAR(CURDATE()) AND MONTH(submitted_at) = MONTH(CURDATE())";
}

$pendingCount = (int) $pdo->query("SELECT COUNT(*) FROM assessment_results WHERE status = 'pending_review'")->fetchColumn();
$totalStudents = (int) $pdo->query('SELECT COUNT(DISTINCT student_id) FROM assessments')->fetchColumn();
$assessmentsPeriod = (int) $pdo->query("SELECT COUNT(*) FROM assessments WHERE status = 'submitted' AND $dateCondSub")->fetchColumn();
$inProgress = (int) $pdo->query("SELECT COUNT(*) FROM assessments WHERE status = 'in_progress'")->fetchColumn();

$totalReviewed = (int) $pdo->query("SELECT COUNT(*) FROM assessment_results ar JOIN assessments a ON a.id = ar.assessment_id WHERE ar.status IN ('approved','rejected') AND $dateCondA")->fetchColumn();
$totalApproved = (int) $pdo->query("SELECT COUNT(*) FROM assessment_results ar JOIN assessments a ON a.id = ar.assessment_id WHERE ar.status = 'approved' AND $dateCondA")->fetchColumn();
$feedbackGiven = (int) $pdo->query("SELECT COUNT(*) FROM counselor_feedback cf JOIN assessments a ON a.id = cf.assessment_id WHERE $dateCondA")->fetchColumn();
$approvalRate = $totalReviewed > 0 ? round(($totalApproved / $totalReviewed) * 100) : 0;

$topCourse = $pdo->query("SELECT c.course_name FROM course_recommendations cr JOIN courses c ON c.id = cr.course_id JOIN assessment_results ar ON ar.id = cr.result_id JOIN assessments a ON a.id = ar.assessment_id WHERE ar.status = 'approved' AND $dateCondA GROUP BY cr.course_id ORDER BY COUNT(*) DESC LIMIT 1")->fetchColumn();
$topCourseName = $topCourse ?: 'N/A';

$topRiasec = $pdo->query("SELECT ar.primary_type FROM assessment_results ar JOIN assessments a ON a.id = ar.assessment_id WHERE $dateCondA GROUP BY ar.primary_type ORDER BY COUNT(*) DESC LIMIT 1")->fetchColumn();
$topRiasecName = $topRiasec ?: 'N/A';

jsonSuccess([
    'pendingCount' => $pendingCount,
    'totalStudents' => $totalStudents,
    'assessmentsPeriod' => $assessmentsPeriod,
    'inProgress' => $inProgress,
    'approvalRate' => $approvalRate,
    'feedbackGiven' => $feedbackGiven,
    'topCourse' => $topCourseName,
    'topRiasec' => $topRiasecName,
]);
