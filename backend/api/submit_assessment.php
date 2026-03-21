<?php
require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/helpers.php';
require_once __DIR__ . '/../config/database.php';

$body = getJsonBody();
$assessmentId = (int) ($body['assessmentId'] ?? 0);
$answers = $body['answers'] ?? [];
if ($assessmentId <= 0 || empty($answers)) {
    jsonError('Assessment ID and answers are required');
    exit;
}

$pdo = getDb();

// Update assessment status
$stmt = $pdo->prepare('UPDATE assessments SET status = ?, submitted_at = NOW() WHERE id = ?');
$stmt->execute(['submitted', $assessmentId]);

// Save answers
$ins = $pdo->prepare('INSERT INTO assessment_answers (assessment_id, question_id, score) VALUES (?, ?, ?)');
foreach ($answers as $a) {
    $qid = (int) ($a['questionId'] ?? 0);
    $score = (int) ($a['score'] ?? 0);
    if ($qid > 0 && $score >= 1 && $score <= 5) {
        $ins->execute([$assessmentId, $qid, $score]);
    }
}

// Get question categories for scoring
$stmtQ = $pdo->prepare('SELECT id, riasec_type FROM questions');
$stmtQ->execute();
$questionTypes = [];
while ($r = $stmtQ->fetch()) {
    $questionTypes[(int) $r['id']] = $r['riasec_type'];
}

// Compute RIASEC scores (sum per type, then percentage)
$totals = ['R' => 0, 'I' => 0, 'A' => 0, 'S' => 0, 'E' => 0, 'C' => 0];
$counts = ['R' => 0, 'I' => 0, 'A' => 0, 'S' => 0, 'E' => 0, 'C' => 0];
foreach ($answers as $a) {
    $qid = (int) ($a['questionId'] ?? 0);
    $score = (int) ($a['score'] ?? 0);
    if (isset($questionTypes[$qid])) {
        $t = $questionTypes[$qid];
        $totals[$t] += $score;
        $counts[$t]++;
    }
}
$maxPossible = 5 * 7; // 7 questions per type, max 5 each
$scores = [];
$maxPerType = 35; // 7 questions * 5 max
foreach (['R', 'I', 'A', 'S', 'E', 'C'] as $t) {
    $raw = $counts[$t] > 0 ? ($totals[$t] / $maxPerType) * 100 : 0;
    $scores[$t] = round(min(100, $raw), 2);
}
arsort($scores);
$sorted = array_keys($scores);
$primary = $sorted[0] ?? 'R';
$secondary = $sorted[1] ?? 'I';
$tertiary = $sorted[2] ?? 'A';

// Insert result
$stmtRes = $pdo->prepare('INSERT INTO assessment_results (assessment_id, status, score_r, score_i, score_a, score_s, score_e, score_c, primary_type, secondary_type, tertiary_type)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)');
$stmtRes->execute([
    $assessmentId,
    'pending_review',
    $scores['R'], $scores['I'], $scores['A'], $scores['S'], $scores['E'], $scores['C'],
    $primary, $secondary, $tertiary,
]);
$resultId = (int) $pdo->lastInsertId();

// Generate course recommendations (match courses by riasec_types containing primary/secondary)
$stmtCourses = $pdo->query('SELECT id, course_code, course_name, description, riasec_types FROM courses');
$recommendations = [];
$rank = 0;
while ($c = $stmtCourses->fetch()) {
    $types = str_split($c['riasec_types']);
    $match = (in_array($primary, $types) ? 0.5 : 0) + (in_array($secondary, $types) ? 0.35 : 0) + (in_array($tertiary, $types) ? 0.15 : 0);
    if ($match > 0) {
        $recommendations[] = [
            'course_id' => (int) $c['id'],
            'match_score' => $match,
            'rank' => ++$rank,
        ];
    }
}
usort($recommendations, fn($a, $b) => $b['match_score'] <=> $a['match_score']);
$topRecs = array_slice($recommendations, 0, 3);
$insRec = $pdo->prepare('INSERT INTO course_recommendations (result_id, course_id, rank_num, match_score) VALUES (?, ?, ?, ?)');
foreach ($topRecs as $i => $r) {
    $insRec->execute([$resultId, $r['course_id'], $i + 1, $r['match_score']]);
}

jsonSuccess(['resultId' => $resultId]);
