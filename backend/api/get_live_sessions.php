<?php
require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/helpers.php';
require_once __DIR__ . '/../config/database.php';

$pdo = getDb();
$totalQuestions = (int) $pdo->query('SELECT COUNT(*) FROM questions')->fetchColumn();

$stmt = $pdo->query("
    SELECT a.id, a.student_id, a.current_question, a.duration_seconds,
           pi.first_name, pi.last_name, pi.grade_level, pi.strand
    FROM assessments a
    JOIN personal_info pi ON pi.id = a.pi_id
    WHERE a.status = 'in_progress'
    ORDER BY a.started_at DESC
");
$sessions = [];
while ($r = $stmt->fetch()) {
    $name = trim($r['first_name'] . ' ' . $r['last_name']);
    $progress = $totalQuestions > 0 ? ($r['current_question'] / $totalQuestions) : 0;
    $sessions[] = [
        'assessmentId' => (int) $r['id'],
        'studentId' => $r['student_id'],
        'studentName' => $name,
        'gradeLevel' => $r['grade_level'],
        'strand' => $r['strand'],
        'currentQuestion' => (int) $r['current_question'],
        'totalQuestions' => $totalQuestions,
        'progress' => round($progress, 2),
        'duration' => (int) $r['duration_seconds'],
    ];
}

$completedToday = (int) $pdo->query("SELECT COUNT(*) FROM assessments WHERE status = 'submitted' AND DATE(submitted_at) = CURDATE()")->fetchColumn();

jsonSuccess([
    'activeSessions' => $sessions,
    'completedToday' => $completedToday,
]);
