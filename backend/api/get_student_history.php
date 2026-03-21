<?php
require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/helpers.php';
require_once __DIR__ . '/../config/database.php';

$studentId = $_GET['studentId'] ?? ($_POST['studentId'] ?? null);
if (empty($studentId)) {
    jsonError('Student ID is required');
    exit;
}

$pdo = getDb();
$stmt = $pdo->prepare("
    SELECT ar.id as result_id, ar.assessment_id, ar.status,
           ar.score_r, ar.score_i, ar.score_a, ar.score_s, ar.score_e, ar.score_c,
           ar.primary_type, ar.secondary_type, ar.tertiary_type,
           a.student_id, a.submitted_at
    FROM assessment_results ar
    JOIN assessments a ON a.id = ar.assessment_id
    WHERE a.student_id = ? AND a.status = 'submitted'
    ORDER BY a.submitted_at DESC
");
$stmt->execute([$studentId]);
$history = [];
while ($r = $stmt->fetch()) {
    $stmtRec = $pdo->prepare('SELECT c.course_name FROM course_recommendations cr JOIN courses c ON c.id = cr.course_id WHERE cr.result_id = ? ORDER BY cr.rank_num');
    $stmtRec->execute([$r['result_id']]);
    $courses = $stmtRec->fetchAll(PDO::FETCH_COLUMN);
    $status = $r['status'] === 'approved' ? 'approved' : ($r['status'] === 'rejected' ? 'rejected' : 'pending_review');
    $history[] = [
        'id' => (string) $r['assessment_id'],
        'assessmentId' => (int) $r['assessment_id'],
        'studentId' => $r['student_id'],
        'completedAt' => $r['submitted_at'],
        'primaryType' => $r['primary_type'],
        'secondaryType' => $r['secondary_type'],
        'tertiaryType' => $r['tertiary_type'],
        'recommendedCourses' => $courses,
        'status' => $status,
    ];
}
jsonSuccess(['history' => $history]);
