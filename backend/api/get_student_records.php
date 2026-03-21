<?php
require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/helpers.php';
require_once __DIR__ . '/../config/database.php';

$status = $_GET['status'] ?? 'all';
$gradeLevel = $_GET['gradeLevel'] ?? 'all';
$strand = $_GET['strand'] ?? 'all';
$dominantType = $_GET['dominantType'] ?? 'all';
$dateFrom = $_GET['dateFrom'] ?? '';
$dateTo = $_GET['dateTo'] ?? '';
$search = trim($_GET['search'] ?? '');

$pdo = getDb();
$sql = "
    SELECT ar.id as result_id, ar.assessment_id, ar.status,
           ar.score_r, ar.score_i, ar.score_a, ar.score_s, ar.score_e, ar.score_c,
           ar.primary_type, ar.secondary_type, ar.tertiary_type,
           a.student_id, a.submitted_at,
           pi.first_name, pi.last_name, pi.grade_level, pi.strand, pi.gender, pi.age
    FROM assessment_results ar
    JOIN assessments a ON a.id = ar.assessment_id
    JOIN personal_info pi ON pi.id = a.pi_id
    WHERE 1=1
";
$params = [];
if ($status !== 'all') {
    $map = ['approved' => 'approved', 'pending_review' => 'pending_review', 'declined' => 'rejected'];
    if (isset($map[$status])) {
        $sql .= ' AND ar.status = ?';
        $params[] = $map[$status];
    }
}
if ($gradeLevel !== 'all') {
    $sql .= ' AND pi.grade_level = ?';
    $params[] = $gradeLevel;
}
if ($strand !== 'all') {
    $sql .= ' AND pi.strand = ?';
    $params[] = $strand;
}
if ($dominantType !== 'all') {
    $sql .= ' AND ar.primary_type = ?';
    $params[] = $dominantType;
}
if ($dateFrom) {
    $sql .= ' AND DATE(a.submitted_at) >= ?';
    $params[] = $dateFrom;
}
if ($dateTo) {
    $sql .= ' AND DATE(a.submitted_at) <= ?';
    $params[] = $dateTo;
}
if ($search !== '') {
    $sql .= ' AND (a.student_id LIKE ? OR pi.first_name LIKE ? OR pi.last_name LIKE ?)';
    $term = '%' . $search . '%';
    $params[] = $term;
    $params[] = $term;
    $params[] = $term;
}
$sql .= ' ORDER BY a.submitted_at DESC';

$stmt = $params ? $pdo->prepare($sql) : $pdo->query($sql);
if ($params) $stmt->execute($params);
$records = [];
while ($r = $stmt->fetch()) {
    $name = trim($r['first_name'] . ' ' . $r['last_name']);
    $statusLabel = $r['status'] === 'approved' ? 'approved' : ($r['status'] === 'rejected' ? 'declined' : 'pending_review');
    $stmtCf = $pdo->prepare('SELECT action, feedback_notes, created_at FROM counselor_feedback WHERE assessment_id = ? ORDER BY created_at DESC LIMIT 1');
    $stmtCf->execute([$r['assessment_id']]);
    $cf = $stmtCf->fetch();
    $records[] = [
        'assessmentId' => (int) $r['assessment_id'],
        'studentId' => $r['student_id'],
        'studentName' => $name,
        'gradeLevel' => $r['grade_level'],
        'strand' => $r['strand'],
        'gender' => $r['gender'],
        'age' => (int) $r['age'],
        'submittedAt' => $r['submitted_at'],
        'status' => $statusLabel,
        'primaryType' => $r['primary_type'],
        'secondaryType' => $r['secondary_type'],
        'tertiaryType' => $r['tertiary_type'],
        'scores' => [
            'R' => (float) $r['score_r'],
            'I' => (float) $r['score_i'],
            'A' => (float) $r['score_a'],
            'S' => (float) $r['score_s'],
            'E' => (float) $r['score_e'],
            'C' => (float) $r['score_c'],
        ],
        'counselorAction' => $cf['action'] ?? null,
        'feedbackNotes' => $cf['feedback_notes'] ?? null,
        'reviewedAt' => $cf['created_at'] ?? null,
    ];
}
jsonSuccess(['records' => $records]);
