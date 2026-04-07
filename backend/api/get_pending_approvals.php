<?php
require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/helpers.php';
require_once __DIR__ . '/../config/database.php';

$pdo = getDb();
$stmt = $pdo->query("
    SELECT ar.id as result_id, ar.assessment_id, ar.status,
           ar.score_r, ar.score_i, ar.score_a, ar.score_s, ar.score_e, ar.score_c,
           ar.primary_type, ar.secondary_type, ar.tertiary_type, ar.ai_analysis,
           a.student_id, a.submitted_at,
           pi.first_name, pi.last_name, pi.grade_level, pi.strand, pi.gender, pi.age
    FROM assessment_results ar
    JOIN assessments a ON a.id = ar.assessment_id
    JOIN personal_info pi ON pi.id = a.pi_id
    WHERE ar.status = 'pending_review'
    ORDER BY a.submitted_at ASC
");
$pending = [];
while ($r = $stmt->fetch()) {
    $scores = [
        ['type' => 'R', 'score' => (int) $r['score_r'], 'percentage' => (float) $r['score_r']],
        ['type' => 'I', 'score' => (int) $r['score_i'], 'percentage' => (float) $r['score_i']],
        ['type' => 'A', 'score' => (int) $r['score_a'], 'percentage' => (float) $r['score_a']],
        ['type' => 'S', 'score' => (int) $r['score_s'], 'percentage' => (float) $r['score_s']],
        ['type' => 'E', 'score' => (int) $r['score_e'], 'percentage' => (float) $r['score_e']],
        ['type' => 'C', 'score' => (int) $r['score_c'], 'percentage' => (float) $r['score_c']],
    ];
    $name = trim($r['first_name'] . ' ' . $r['last_name']);
    $stmtRec = $pdo->prepare('SELECT c.id, c.course_code, c.course_name, c.description, c.riasec_types, cr.match_score FROM course_recommendations cr JOIN courses c ON c.id = cr.course_id WHERE cr.result_id = ? ORDER BY cr.rank_num LIMIT 3');
    $stmtRec->execute([$r['result_id']]);
    $recs = [];
    while ($rec = $stmtRec->fetch()) {
        $types = str_split($rec['riasec_types']);
        $recs[] = [
            'id' => (string) $rec['id'],
            'courseCode' => $rec['course_code'],
            'courseName' => $rec['course_name'],
            'description' => $rec['description'],
            'matchingTypes' => $types,
            'matchScore' => (float) $rec['match_score'],
        ];
    }
    $pending[] = [
        'assessmentId' => (int) $r['assessment_id'],
        'resultId' => (int) $r['result_id'],
        'student' => [
            'id' => $r['student_id'],
            'name' => $name,
            'email' => '',
            'studentNumber' => $r['student_id'],
            'course' => 'Undecided',
            'yearLevel' => 1,
        ],
        'assessment' => [
            'id' => (string) $r['assessment_id'],
            'studentId' => $r['student_id'],
            'completedAt' => $r['submitted_at'],
            'scores' => $scores,
            'primaryType' => $r['primary_type'],
            'secondaryType' => $r['secondary_type'],
            'tertiaryType' => $r['tertiary_type'],
            'aiAnalysis' => $r['ai_analysis'],
            'recommendedCourses' => array_column($recs, 'courseName'),
            'status' => 'pending',
        ],
        'recommendations' => $recs,
        'submittedAt' => $r['submitted_at'],
    ];
}
jsonSuccess(['pendingApprovals' => $pending]);
