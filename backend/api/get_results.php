<?php
require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/helpers.php';
require_once __DIR__ . '/../config/database.php';

$assessmentId = (int) ($_GET['assessmentId'] ?? 0);
if ($assessmentId <= 0) {
    jsonError('Assessment ID is required');
    exit;
}

$pdo = getDb();
$stmt = $pdo->prepare('
    SELECT ar.id, ar.status, ar.score_r, ar.score_i, ar.score_a, ar.score_s, ar.score_e, ar.score_c, ar.primary_type, ar.secondary_type, ar.tertiary_type, ar.ai_analysis,
           cf.feedback_notes
    FROM assessment_results ar 
    LEFT JOIN counselor_feedback cf ON cf.assessment_id = ar.assessment_id
    WHERE ar.assessment_id = ?
    ORDER BY cf.id DESC LIMIT 1
');
$stmt->execute([$assessmentId]);
$res = $stmt->fetch();
if (!$res) {
    jsonError('Results not found');
    exit;
}

$scores = [
    'R' => ['score' => (float) $res['score_r'], 'percentage' => (float) $res['score_r']],
    'I' => ['score' => (float) $res['score_i'], 'percentage' => (float) $res['score_i']],
    'A' => ['score' => (float) $res['score_a'], 'percentage' => (float) $res['score_a']],
    'S' => ['score' => (float) $res['score_s'], 'percentage' => (float) $res['score_s']],
    'E' => ['score' => (float) $res['score_e'], 'percentage' => (float) $res['score_e']],
    'C' => ['score' => (float) $res['score_c'], 'percentage' => (float) $res['score_c']],
];

$stmtRec = $pdo->prepare('SELECT c.course_code, c.course_name, c.description, c.riasec_types
    FROM course_recommendations cr JOIN courses c ON c.id = cr.course_id
    WHERE cr.result_id = ? ORDER BY cr.rank_num LIMIT 3');
$stmtRec->execute([$res['id']]);
$recs = [];
while ($r = $stmtRec->fetch()) {
    $recs[] = [
        'CourseCode' => $r['course_code'],
        'CourseName' => $r['course_name'],
        'RIASECCategory' => substr($r['riasec_types'], 0, 1),
        'Explanation' => $r['description'],
    ];
}

$statusMap = ['pending_review' => 'pending_review', 'approved' => 'approved', 'rejected' => 'rejected'];
jsonSuccess([
    'scores' => $scores,
    'primaryType' => $res['primary_type'],
    'secondaryType' => $res['secondary_type'],
    'tertiaryType' => $res['tertiary_type'],
    'recommendations' => $recs,
    'assessmentStatus' => $statusMap[$res['status']] ?? 'pending_review',
    'feedbackNotes' => $res['feedback_notes'],
    'aiAnalysis' => $res['ai_analysis'],
]);
