<?php
require_once __DIR__ . '/cors.php';
require_once __DIR__ . '/helpers.php';
require_once __DIR__ . '/../config/database.php';
require_once __DIR__ . '/../config/ai.php';

$body = getJsonBody();
$assessmentId = (int) ($body['assessmentId'] ?? 0);
$answers = $body['answers'] ?? [];
if ($assessmentId <= 0 || empty($answers)) {
    jsonError('Assessment ID and answers are required');
    exit;
}

ignore_user_abort(true);
set_time_limit(60);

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
$coursesInfo = [];
$rank = 0;
while ($c = $stmtCourses->fetch()) {
    $coursesInfo[(int) $c['id']] = $c;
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
$topCourseNames = [];
foreach ($topRecs as $i => $r) {
    $insRec->execute([$resultId, $r['course_id'], $i + 1, $r['match_score']]);
    $topCourseNames[] = $coursesInfo[$r['course_id']]['course_name'];
}

// ---------------------------------------------------------
// Call Gemini API for Personalized Analysis
// ---------------------------------------------------------
$aiAnalysis = null;
if (defined('GEMINI_API_KEY') && !empty(GEMINI_API_KEY)) {
    $scoresText = "R: {$scores['R']}%, I: {$scores['I']}%, A: {$scores['A']}%, S: {$scores['S']}%, E: {$scores['E']}%, C: {$scores['C']}%";
    $coursesText = implode(", ", $topCourseNames);
    
    $prompt = "You are an expert, encouraging career guidance counselor. A student just completed the RIASEC personality test. "
            . "Their scores are: $scoresText. Their dominant trait code is $primary$secondary$tertiary. "
            . "Based on these exact scores, the system has recommended the following college degree programs: $coursesText. "
            . "Write a 2-paragraph personalized analysis addressing the student directly. Explain exactly why their specific score breakdown makes them a great fit for these recommended courses. Be highly encouraging and insightful, but concise.";

    $url = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=' . GEMINI_API_KEY;
    $data = [
        'contents' => [
            ['parts' => [['text' => $prompt]]]
        ]
    ];
    
    $ch = curl_init($url);
    curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
    curl_setopt($ch, CURLOPT_HTTPHEADER, ['Content-Type: application/json']);
    curl_setopt($ch, CURLOPT_POST, true);
    curl_setopt($ch, CURLOPT_POSTFIELDS, json_encode($data));
    curl_setopt($ch, CURLOPT_SSL_VERIFYPEER, false);
    curl_setopt($ch, CURLOPT_TIMEOUT, 15);
    
    $result = curl_exec($ch);
    $curlError = curl_error($ch);
    curl_close($ch);
    
    if ($result) {
        $json = json_decode($result, true);
        if (isset($json['candidates'][0]['content']['parts'][0]['text'])) {
            $aiAnalysis = $json['candidates'][0]['content']['parts'][0]['text'];
            
            $updAi = $pdo->prepare('UPDATE assessment_results SET ai_analysis = ? WHERE id = ?');
            $updAi->execute([$aiAnalysis, $resultId]);
            file_put_contents(__DIR__ . '/debug_ai.txt', "SUCCESS! ResultID: $resultId | " . date('H:i:s') . "\n", FILE_APPEND);
        } else {
            file_put_contents(__DIR__ . '/debug_ai.txt', "JSON Error: " . print_r($json, true) . " | " . date('H:i:s') . "\n", FILE_APPEND);
        }
    } else {
        file_put_contents(__DIR__ . '/debug_ai.txt', "CURL Error: $curlError | " . date('H:i:s') . "\n", FILE_APPEND);
    }
} else {
    file_put_contents(__DIR__ . '/debug_ai.txt', "API KEY BLANK | " . date('H:i:s') . "\n", FILE_APPEND);
}

// Ensure the response is sent correctly and flush it out immediately if possible
echo json_encode(['status' => 'success', 'resultId' => $resultId]);
exit;
